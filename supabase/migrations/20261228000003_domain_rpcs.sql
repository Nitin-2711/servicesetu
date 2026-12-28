-- ServiceSetu Phase 2: Server-Side Validated Domain RPCs
-- Mirrors JobFlow and DemoStore invariants on the server.
-- All money is integer paise. Business hours are 09:00–18:00 Asia/Kolkata.

CREATE OR REPLACE FUNCTION public._assert_active_business(p_business_id uuid)
RETURNS public.businesses
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_business public.businesses;
BEGIN
  SELECT * INTO v_business
  FROM public.businesses
  WHERE id = p_business_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Business not found.' USING ERRCODE = 'P0002';
  END IF;

  IF NOT v_business.active THEN
    RAISE EXCEPTION 'This business is suspended.' USING ERRCODE = '42501';
  END IF;

  RETURN v_business;
END;
$$;

CREATE OR REPLACE FUNCTION public._assert_valid_slot(
  p_business_id uuid,
  p_scheduled_at timestamptz,
  p_duration_minutes integer,
  p_customer_id uuid,
  p_technician_id uuid DEFAULT NULL,
  p_excluding_job_id uuid DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_local_start timestamp;
  v_local_end timestamp;
  v_has_overlap boolean;
BEGIN
  IF p_scheduled_at <= now() THEN
    RAISE EXCEPTION 'Choose a future appointment.' USING ERRCODE = '22023';
  END IF;

  v_local_start := p_scheduled_at AT TIME ZONE 'Asia/Kolkata';
  v_local_end := (p_scheduled_at + make_interval(mins => p_duration_minutes)) AT TIME ZONE 'Asia/Kolkata';

  IF v_local_start::date <> v_local_end::date
     OR extract(hour FROM v_local_start) < 9
     OR extract(hour FROM v_local_end) > 18
     OR (extract(hour FROM v_local_end) = 18 AND extract(minute FROM v_local_end) > 0) THEN
    RAISE EXCEPTION 'Appointments must fit within 9:00 AM–6:00 PM IST.' USING ERRCODE = '22023';
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM public.jobs j
    WHERE j.business_id = p_business_id
      AND j.status <> 'cancelled'
      AND (p_excluding_job_id IS NULL OR j.id <> p_excluding_job_id)
      AND (
        j.customer_id = p_customer_id
        OR (p_technician_id IS NOT NULL AND j.technician_id = p_technician_id)
      )
      AND p_scheduled_at < (j.scheduled_at + make_interval(mins => j.duration_minutes))
      AND j.scheduled_at < (p_scheduled_at + make_interval(mins => p_duration_minutes))
  ) INTO v_has_overlap;

  IF v_has_overlap THEN
    RAISE EXCEPTION 'This appointment overlaps an existing booking. Choose another slot.'
      USING ERRCODE = '23505';
  END IF;
END;
$$;

CREATE OR REPLACE FUNCTION public.create_booking(
  p_business_id uuid,
  p_customer_id uuid,
  p_service_id uuid,
  p_scheduled_at timestamptz,
  p_request_id text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_business public.businesses;
  v_service public.services;
  v_customer public.customers;
  v_is_owner boolean;
  v_is_customer boolean;
  v_job_number integer;
  v_code text;
  v_job_id uuid;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required.' USING ERRCODE = '42501';
  END IF;

  IF p_request_id IS NULL OR char_length(btrim(p_request_id)) = 0 THEN
    RAISE EXCEPTION 'A request ID is required.' USING ERRCODE = '22023';
  END IF;

  v_business := public._assert_active_business(p_business_id);
  v_is_owner := public.has_business_role(p_business_id, ARRAY['owner']::public.app_role[]);
  v_is_customer := public.has_business_role(p_business_id, ARRAY['customer']::public.app_role[]);

  IF NOT v_is_owner AND NOT v_is_customer THEN
    RAISE EXCEPTION 'This role cannot book services.' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_customer
  FROM public.customers
  WHERE id = p_customer_id AND business_id = p_business_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Customer not found in this business.' USING ERRCODE = 'P0002';
  END IF;

  IF NOT v_is_owner AND v_customer.user_id IS DISTINCT FROM auth.uid() THEN
    RAISE EXCEPTION 'Customers can only book for themselves.' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_service
  FROM public.services
  WHERE id = p_service_id AND business_id = p_business_id AND active = true;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Service not found in this business.' USING ERRCODE = 'P0002';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.jobs
    WHERE business_id = p_business_id AND idempotency_key = btrim(p_request_id)
  ) THEN
    RAISE EXCEPTION 'This request has already been submitted.' USING ERRCODE = '23505';
  END IF;

  PERFORM public._assert_valid_slot(
    p_business_id,
    p_scheduled_at,
    v_service.duration_minutes,
    p_customer_id
  );

  INSERT INTO public.business_counters (business_id, next_job_number, next_invoice_number)
  VALUES (p_business_id, 1002, 1)
  ON CONFLICT (business_id) DO UPDATE
    SET next_job_number = public.business_counters.next_job_number + 1
  RETURNING next_job_number - 1 INTO v_job_number;

  v_code := upper(left(replace(v_business.slug, '-', ''), 8)) || '-' || v_job_number::text;

  INSERT INTO public.jobs (
    code,
    business_id,
    customer_id,
    service_id,
    scheduled_at,
    duration_minutes,
    amount_paise,
    collected_paise,
    status,
    idempotency_key,
    created_by
  )
  VALUES (
    v_code,
    p_business_id,
    p_customer_id,
    p_service_id,
    p_scheduled_at,
    v_service.duration_minutes,
    v_service.price_paise,
    0,
    'requested',
    btrim(p_request_id),
    auth.uid()
  )
  RETURNING id INTO v_job_id;

  INSERT INTO public.job_events (business_id, job_id, actor_id, message)
  VALUES (p_business_id, v_job_id, auth.uid(), 'Booking requested');

  RETURN v_job_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.transition_job(
  p_job_id uuid,
  p_next public.job_status,
  p_technician_id uuid DEFAULT NULL,
  p_quote_paise bigint DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_job public.jobs;
  v_business public.businesses;
  v_is_owner boolean;
  v_is_customer boolean;
  v_is_technician boolean;
  v_allowed boolean := false;
  v_role_allowed boolean := false;
  v_has_overlap boolean := false;
  v_invoice_number text := NULL;
  v_inv_seq integer;
  v_event_message text;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required.' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_job
  FROM public.jobs
  WHERE id = p_job_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found.' USING ERRCODE = 'P0002';
  END IF;

  v_business := public._assert_active_business(v_job.business_id);

  v_is_owner := COALESCE(public.has_business_role(v_job.business_id, ARRAY['owner']::public.app_role[]), false);
  v_is_customer := COALESCE(v_job.customer_id = public.current_customer_id(v_job.business_id), false);
  v_is_technician := COALESCE(
    v_job.technician_id IS NOT NULL
    AND v_job.technician_id = public.current_technician_id(v_job.business_id),
    false
  );

  IF NOT v_is_owner AND NOT v_is_customer AND NOT v_is_technician THEN
    RAISE EXCEPTION 'This job is not available to your role or business.' USING ERRCODE = '42501';
  END IF;

  -- Allowed state transitions (matches JobFlow.transitions in Dart).
  v_allowed := (v_job.status, p_next) IN (
    ('requested', 'confirmed'),
    ('requested', 'cancelled'),
    ('confirmed', 'assigned'),
    ('confirmed', 'cancelled'),
    ('assigned', 'accepted'),
    ('assigned', 'confirmed'),
    ('assigned', 'cancelled'),
    ('accepted', 'inspecting'),
    ('accepted', 'cancelled'),
    ('inspecting', 'quoted'),
    ('inspecting', 'cancelled'),
    ('quoted', 'approved'),
    ('quoted', 'inspecting'),
    ('quoted', 'cancelled'),
    ('approved', 'in_progress'),
    ('approved', 'cancelled'),
    ('in_progress', 'completed'),
    ('completed', 'paid')
  );

  IF NOT v_allowed THEN
    RAISE EXCEPTION 'This transition is not allowed.' USING ERRCODE = '22023';
  END IF;

  IF p_next = 'paid' THEN
    RAISE EXCEPTION 'Record the payment using record_job_payment.' USING ERRCODE = '22023';
  END IF;

  -- Role authorization (matches JobFlow.roleCanMove in Dart).
  IF p_next = 'cancelled' THEN
    v_role_allowed := v_is_owner OR (v_is_customer AND v_job.status = 'requested');
  ELSIF v_job.status = 'quoted' THEN
    v_role_allowed := v_is_customer;
  ELSIF (p_next = 'confirmed' AND v_job.status = 'requested') OR p_next = 'assigned' THEN
    v_role_allowed := v_is_owner;
  ELSE
    v_role_allowed := v_is_technician;
  END IF;

  IF NOT COALESCE(v_role_allowed, false) THEN
    RAISE EXCEPTION 'This transition is not allowed for your role.' USING ERRCODE = '42501';
  END IF;

  IF p_next = 'assigned' THEN
    IF p_technician_id IS NULL OR NOT EXISTS (
      SELECT 1 FROM public.technicians
      WHERE id = p_technician_id
        AND business_id = v_job.business_id
        AND active = true
    ) THEN
      RAISE EXCEPTION 'Select an active technician from this business.' USING ERRCODE = '22023';
    END IF;

    SELECT EXISTS (
      SELECT 1
      FROM public.jobs other
      WHERE other.business_id = v_job.business_id
        AND other.id <> v_job.id
        AND other.technician_id = p_technician_id
        AND other.status NOT IN ('paid', 'cancelled', 'completed')
        AND v_job.scheduled_at < (other.scheduled_at + make_interval(mins => other.duration_minutes))
        AND other.scheduled_at < (v_job.scheduled_at + make_interval(mins => v_job.duration_minutes))
    ) INTO v_has_overlap;

    IF v_has_overlap THEN
      RAISE EXCEPTION 'This technician already has a job in that time slot.' USING ERRCODE = '23505';
    END IF;
  END IF;

  IF p_next = 'quoted' AND (p_quote_paise IS NULL OR p_quote_paise <= 0) THEN
    RAISE EXCEPTION 'Enter a positive quotation amount.' USING ERRCODE = '22023';
  END IF;

  IF p_next = 'completed' THEN
    INSERT INTO public.business_counters (business_id, next_job_number, next_invoice_number)
    VALUES (v_job.business_id, 1001, 2)
    ON CONFLICT (business_id) DO UPDATE
      SET next_invoice_number = public.business_counters.next_invoice_number + 1
    RETURNING next_invoice_number - 1 INTO v_inv_seq;

    v_invoice_number := upper(left(replace(v_business.slug, '-', ''), 8))
      || '-INV-' || lpad(v_inv_seq::text, 4, '0');
  END IF;

  v_event_message := CASE
    WHEN p_next = 'confirmed' AND v_job.status = 'assigned' THEN 'Assignment declined · returned to owner'
    WHEN p_next = 'inspecting' AND v_job.status = 'quoted' THEN 'Quotation rejected · inspection reopened'
    ELSE initcap(replace(p_next::text, '_', ' '))
  END;

  UPDATE public.jobs
  SET
    status = p_next,
    technician_id = CASE
      WHEN p_next = 'confirmed' AND v_job.status = 'assigned' THEN NULL
      WHEN p_next = 'assigned' THEN p_technician_id
      ELSE technician_id
    END,
    amount_paise = CASE
      WHEN p_next = 'quoted' THEN p_quote_paise
      ELSE amount_paise
    END,
    invoice_number = COALESCE(v_invoice_number, invoice_number)
  WHERE id = v_job.id;

  INSERT INTO public.job_events (business_id, job_id, actor_id, message)
  VALUES (v_job.business_id, v_job.id, auth.uid(), v_event_message);
END;
$$;

CREATE OR REPLACE FUNCTION public.record_job_payment(
  p_job_id uuid,
  p_amount_paise bigint,
  p_request_id text,
  p_method text DEFAULT 'cash'
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_job public.jobs;
  v_is_owner boolean;
  v_is_technician boolean;
  v_total bigint;
  v_payment_id uuid;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required.' USING ERRCODE = '42501';
  END IF;

  IF p_request_id IS NULL OR char_length(btrim(p_request_id)) = 0 THEN
    RAISE EXCEPTION 'A payment request ID is required.' USING ERRCODE = '22023';
  END IF;

  IF p_method NOT IN ('cash', 'upi', 'card', 'bank_transfer') THEN
    RAISE EXCEPTION 'Unsupported payment method.' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_job
  FROM public.jobs
  WHERE id = p_job_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found.' USING ERRCODE = 'P0002';
  END IF;

  PERFORM public._assert_active_business(v_job.business_id);

  v_is_owner := COALESCE(public.has_business_role(v_job.business_id, ARRAY['owner']::public.app_role[]), false);
  v_is_technician := COALESCE(
    v_job.technician_id IS NOT NULL
    AND v_job.technician_id = public.current_technician_id(v_job.business_id),
    false
  );

  IF NOT v_is_owner AND NOT v_is_technician THEN
    RAISE EXCEPTION 'Only the owner or assigned technician can record payments.'
      USING ERRCODE = '42501';
  END IF;

  IF v_job.status <> 'completed' THEN
    RAISE EXCEPTION 'Complete the service before collecting payment.' USING ERRCODE = '22023';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.payments
    WHERE business_id = v_job.business_id AND idempotency_key = btrim(p_request_id)
  ) THEN
    RAISE EXCEPTION 'This payment has already been recorded.' USING ERRCODE = '23505';
  END IF;

  IF p_amount_paise IS NULL OR p_amount_paise <= 0 OR p_amount_paise > (v_job.amount_paise - v_job.collected_paise) THEN
    RAISE EXCEPTION 'Enter an amount up to the outstanding balance.' USING ERRCODE = '22023';
  END IF;

  v_total := v_job.collected_paise + p_amount_paise;

  INSERT INTO public.payments (
    business_id,
    job_id,
    amount_paise,
    method,
    recorded_by,
    idempotency_key
  )
  VALUES (
    v_job.business_id,
    v_job.id,
    p_amount_paise,
    p_method,
    auth.uid(),
    btrim(p_request_id)
  )
  RETURNING id INTO v_payment_id;

  UPDATE public.jobs
  SET
    collected_paise = v_total,
    status = CASE WHEN v_total = v_job.amount_paise THEN 'paid'::public.job_status ELSE 'completed'::public.job_status END,
    paid_at = now()
  WHERE id = v_job.id;

  INSERT INTO public.job_events (business_id, job_id, actor_id, message)
  VALUES (
    v_job.business_id,
    v_job.id,
    auth.uid(),
    format('Payment recorded (%s): ₹%s', p_method, to_char(p_amount_paise / 100.0, 'FM999999990.00'))
  );

  RETURN v_payment_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.reschedule_job(
  p_job_id uuid,
  p_scheduled_at timestamptz
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_job public.jobs;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required.' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_job
  FROM public.jobs
  WHERE id = p_job_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found.' USING ERRCODE = 'P0002';
  END IF;

  PERFORM public._assert_active_business(v_job.business_id);

  IF NOT public.has_business_role(v_job.business_id, ARRAY['owner']::public.app_role[]) THEN
    RAISE EXCEPTION 'Only the business owner can reschedule bookings.' USING ERRCODE = '42501';
  END IF;

  IF v_job.status NOT IN ('requested', 'confirmed') THEN
    RAISE EXCEPTION 'Only unassigned bookings can be rescheduled.' USING ERRCODE = '22023';
  END IF;

  PERFORM public._assert_valid_slot(
    v_job.business_id,
    p_scheduled_at,
    v_job.duration_minutes,
    v_job.customer_id,
    NULL,
    v_job.id
  );

  UPDATE public.jobs
  SET scheduled_at = p_scheduled_at
  WHERE id = v_job.id;

  INSERT INTO public.job_events (business_id, job_id, actor_id, message)
  VALUES (v_job.business_id, v_job.id, auth.uid(), 'Appointment rescheduled');
END;
$$;

CREATE OR REPLACE FUNCTION public.toggle_business_active(
  p_business_id uuid,
  p_active boolean
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
BEGIN
  IF auth.uid() IS NULL OR NOT public.is_platform_admin() THEN
    RAISE EXCEPTION 'Platform administrator access is required.' USING ERRCODE = '42501';
  END IF;

  UPDATE public.businesses
  SET active = p_active
  WHERE id = p_business_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Business not found.' USING ERRCODE = 'P0002';
  END IF;
END;
$$;

-- Lock down internal helper RPCs; grant only public domain RPCs to authenticated.
REVOKE ALL ON FUNCTION public._assert_active_business(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public._assert_valid_slot(uuid, timestamptz, integer, uuid, uuid, uuid) FROM PUBLIC, anon, authenticated;

REVOKE ALL ON FUNCTION public.create_booking(uuid, uuid, uuid, timestamptz, text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.transition_job(uuid, public.job_status, uuid, bigint) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.record_job_payment(uuid, bigint, text, text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.reschedule_job(uuid, timestamptz) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.toggle_business_active(uuid, boolean) FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.create_booking(uuid, uuid, uuid, timestamptz, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.transition_job(uuid, public.job_status, uuid, bigint) TO authenticated;
GRANT EXECUTE ON FUNCTION public.record_job_payment(uuid, bigint, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.reschedule_job(uuid, timestamptz) TO authenticated;
GRANT EXECUTE ON FUNCTION public.toggle_business_active(uuid, boolean) TO authenticated;
