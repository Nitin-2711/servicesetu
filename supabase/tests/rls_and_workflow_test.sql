-- ServiceSetu Phase 2: RLS, Authentication & Tenant Isolation Verification
-- Designed to run against a real PostgreSQL instance with the Supabase migrations applied.
\set ON_ERROR_STOP on

-- Helper to assert an operation raises an exception.
CREATE OR REPLACE FUNCTION pg_temp.assert_fails(p_label text, p_sql text)
RETURNS void
LANGUAGE plpgsql
AS $$
BEGIN
  BEGIN
    EXECUTE p_sql;
  EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'PASS (rejected as expected): % [%]', p_label, SQLERRM;
    RETURN;
  END;
  RAISE EXCEPTION 'FAIL (expected failure, but succeeded): %', p_label;
END;
$$;

CREATE OR REPLACE FUNCTION pg_temp.assert_eq_int(p_label text, p_actual bigint, p_expected bigint)
RETURNS void
LANGUAGE plpgsql
AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION 'FAIL: % (expected %, got %)', p_label, p_expected, p_actual;
  END IF;
  RAISE NOTICE 'PASS: % = %', p_label, p_actual;
END;
$$;

-- Helper to switch simulated Supabase auth context.
CREATE OR REPLACE FUNCTION pg_temp.set_user(p_user_id uuid)
RETURNS void
LANGUAGE plpgsql
AS $$
BEGIN
  PERFORM set_config('request.jwt.claim.sub', COALESCE(p_user_id::text, ''), false);
END;
$$;

-- Seed fictional users for 2 independent tenants + 1 platform admin.
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('10000000-0000-4000-8000-000000000001', 'admin@servicesetu.test', '{"full_name":"Platform Admin"}'),
  ('10000000-0000-4000-8000-000000000002', 'owner.ro@servicesetu.test', '{"full_name":"RO Owner"}'),
  ('10000000-0000-4000-8000-000000000003', 'tech1.ro@servicesetu.test', '{"full_name":"Ravi Kumar"}'),
  ('10000000-0000-4000-8000-000000000004', 'tech2.ro@servicesetu.test', '{"full_name":"Imran Khan"}'),
  ('10000000-0000-4000-8000-000000000005', 'cust1.ro@servicesetu.test', '{"full_name":"Aarav Sharma"}'),
  ('10000000-0000-4000-8000-000000000006', 'cust2.ro@servicesetu.test', '{"full_name":"Priya Verma"}'),
  ('10000000-0000-4000-8000-000000000007', 'owner.ac@servicesetu.test', '{"full_name":"AC Owner"}'),
  ('10000000-0000-4000-8000-000000000008', 'tech1.ac@servicesetu.test', '{"full_name":"Sahil Ansari"}'),
  ('10000000-0000-4000-8000-000000000009', 'cust1.ac@servicesetu.test', '{"full_name":"Ananya Patel"}')
ON CONFLICT (id) DO NOTHING;

-- Verify profile trigger auto-created rows.
SELECT pg_temp.assert_eq_int(
  'auth.users trigger creates profile rows',
  (SELECT count(*) FROM public.profiles),
  9
);

-- Elevate platform admin as superuser.
UPDATE public.profiles SET is_platform_admin = true WHERE id = '10000000-0000-4000-8000-000000000001';

-- Assign memberships.
INSERT INTO public.memberships (business_id, user_id, role) VALUES
  ('00000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000002', 'owner'),
  ('00000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000003', 'technician'),
  ('00000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000004', 'technician'),
  ('00000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000005', 'customer'),
  ('00000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000006', 'customer'),
  ('00000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000007', 'owner'),
  ('00000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000008', 'technician'),
  ('00000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000009', 'customer');

-- Create customers and technicians linked to auth users.
INSERT INTO public.customers (id, business_id, user_id, name, phone, area) VALUES
  ('20000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000005', 'Aarav Sharma', '9876501001', 'Civil Lines'),
  ('20000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000006', 'Priya Verma', '9876501002', 'Rajendra Nagar'),
  ('20000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000009', 'Ananya Patel', '9876502001', 'Civil Lines');

INSERT INTO public.technicians (id, business_id, user_id, name, specialty) VALUES
  ('30000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000003', 'Ravi Kumar', 'RO specialist'),
  ('30000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000004', 'Imran Khan', 'Installation specialist'),
  ('30000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000008', 'Sahil Ansari', 'AC specialist');

-- Test composite FK blocks cross-tenant job insertion even for superuser.
SELECT pg_temp.assert_fails(
  'composite FK blocks cross-tenant customer on job',
  $$INSERT INTO public.jobs (code, business_id, customer_id, service_id, scheduled_at, duration_minutes, amount_paise)
    VALUES ('BAD-1', '00000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000101', now() + interval '2 days', 60, 49900)$$
);

-- 1. ANON access denied across tables and RPCs.
SET ROLE anon;
SELECT pg_temp.set_user(NULL);
SELECT pg_temp.assert_fails('anon cannot read businesses', 'SELECT count(*) FROM public.businesses');
SELECT pg_temp.assert_fails('anon cannot read jobs', 'SELECT count(*) FROM public.jobs');
SELECT pg_temp.assert_fails(
  'anon cannot call create_booking',
  $$SELECT public.create_booking('00000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000101', now() + interval '2 days', 'anon-req')$$
);
RESET ROLE;

-- 2. Authenticated RO Owner: isolation, privilege guards, and full booking workflow.
SET ROLE authenticated;
SELECT pg_temp.set_user('10000000-0000-4000-8000-000000000002');

SELECT pg_temp.assert_eq_int('RO owner sees only 1 business', (SELECT count(*) FROM public.businesses), 1);
SELECT pg_temp.assert_eq_int('RO owner sees only 2 RO customers', (SELECT count(*) FROM public.customers), 2);
SELECT pg_temp.assert_eq_int('RO owner sees only 2 RO services', (SELECT count(*) FROM public.services), 2);

-- Cannot self-escalate to platform admin.
SELECT pg_temp.assert_fails(
  'owner cannot self-escalate is_platform_admin',
  $$UPDATE public.profiles SET is_platform_admin = true WHERE id = '10000000-0000-4000-8000-000000000002'$$
);

-- Cannot grant admin membership role.
SELECT pg_temp.assert_fails(
  'owner cannot insert admin membership',
  $$INSERT INTO public.memberships (business_id, user_id, role) VALUES ('00000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000009', 'admin')$$
);

-- Cannot toggle business active status directly or via RPC.
SELECT pg_temp.assert_fails(
  'owner cannot update businesses.active',
  $$UPDATE public.businesses SET active = false WHERE id = '00000000-0000-4000-8000-000000000001'$$
);
SELECT pg_temp.assert_fails(
  'owner cannot call toggle_business_active',
  $$SELECT public.toggle_business_active('00000000-0000-4000-8000-000000000001', false)$$
);

-- Cannot write directly to jobs or payments.
SELECT pg_temp.assert_fails(
  'authenticated cannot directly insert jobs',
  $$INSERT INTO public.jobs (code, business_id, customer_id, service_id, scheduled_at, duration_minutes, amount_paise)
    VALUES ('DIRECT-1', '00000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000101', now() + interval '2 days', 60, 49900)$$
);

-- Compute a valid future 10:00 AM IST slot.
DO $$
DECLARE
  v_slot_1 timestamptz := ((current_date + 2) + time '10:00') AT TIME ZONE 'Asia/Kolkata';
  v_slot_bad_hour timestamptz := ((current_date + 3) + time '18:00') AT TIME ZONE 'Asia/Kolkata';
  v_job_1 uuid;
  v_job_2 uuid;
  v_job_status public.job_status;
  v_invoice text;
  v_collected bigint;
  v_ac_count bigint;
BEGIN
  -- Create booking #1 for Aarav.
  v_job_1 := public.create_booking(
    '00000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000001',
    '00000000-0000-4000-8000-000000000101',
    v_slot_1,
    'req-001'
  );
  RAISE NOTICE 'PASS: created job_1 = %', v_job_1;

  -- Duplicate request ID rejected.
  PERFORM pg_temp.assert_fails(
    'duplicate booking request_id rejected',
    format(
      'SELECT public.create_booking(%L, %L, %L, %L, %L)',
      '00000000-0000-4000-8000-000000000001',
      '20000000-0000-4000-8000-000000000001',
      '00000000-0000-4000-8000-000000000101',
      v_slot_1 + interval '1 day',
      'req-001'
    )
  );

  -- Overlapping customer slot rejected.
  PERFORM pg_temp.assert_fails(
    'overlapping customer booking rejected',
    format(
      'SELECT public.create_booking(%L, %L, %L, %L, %L)',
      '00000000-0000-4000-8000-000000000001',
      '20000000-0000-4000-8000-000000000001',
      '00000000-0000-4000-8000-000000000101',
      v_slot_1,
      'req-overlap'
    )
  );

  -- Outside business hours rejected.
  PERFORM pg_temp.assert_fails(
    'booking outside 9-6 IST rejected',
    format(
      'SELECT public.create_booking(%L, %L, %L, %L, %L)',
      '00000000-0000-4000-8000-000000000001',
      '20000000-0000-4000-8000-000000000001',
      '00000000-0000-4000-8000-000000000101',
      v_slot_bad_hour,
      'req-late'
    )
  );

  -- Cannot skip straight to completed.
  PERFORM pg_temp.assert_fails(
    'cannot skip workflow to completed',
    format('SELECT public.transition_job(%L, %L)', v_job_1, 'completed')
  );

  -- Confirm job_1 and create job_2 for Priya at same slot.
  PERFORM public.transition_job(v_job_1, 'confirmed');
  v_job_2 := public.create_booking(
    '00000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000002',
    '00000000-0000-4000-8000-000000000101',
    v_slot_1,
    'req-002'
  );
  PERFORM public.transition_job(v_job_2, 'confirmed');

  -- Cross-tenant technician assignment rejected.
  PERFORM pg_temp.assert_fails(
    'cross-tenant technician assignment rejected',
    format('SELECT public.transition_job(%L, %L, %L)', v_job_1, 'assigned', '30000000-0000-4000-8000-000000000003')
  );

  -- Assign Ravi to job_1; overlapping assignment of Ravi to job_2 rejected.
  PERFORM public.transition_job(v_job_1, 'assigned', '30000000-0000-4000-8000-000000000001');
  PERFORM pg_temp.assert_fails(
    'overlapping technician assignment rejected',
    format('SELECT public.transition_job(%L, %L, %L)', v_job_2, 'assigned', '30000000-0000-4000-8000-000000000001')
  );
  PERFORM public.transition_job(v_job_2, 'assigned', '30000000-0000-4000-8000-000000000002');

  -- Switch to AC owner: must see 0 RO jobs, events, or payments!
  PERFORM pg_temp.set_user('10000000-0000-4000-8000-000000000007');
  SELECT count(*) INTO v_ac_count FROM public.jobs;
  PERFORM pg_temp.assert_eq_int('AC owner sees 0 RO jobs', v_ac_count, 0);
  PERFORM pg_temp.assert_eq_int('AC owner sees 0 RO job_events', (SELECT count(*) FROM public.job_events), 0);
  PERFORM pg_temp.assert_eq_int('AC owner sees 0 RO payments', (SELECT count(*) FROM public.payments), 0);
  PERFORM pg_temp.assert_fails(
    'AC owner cannot transition RO job',
    format('SELECT public.transition_job(%L, %L)', v_job_1, 'cancelled')
  );

  -- Switch to RO Customer 2 (Priya): sees only job_2, cannot book for Aarav.
  PERFORM pg_temp.set_user('10000000-0000-4000-8000-000000000006');
  PERFORM pg_temp.assert_eq_int('Customer 2 sees only 1 job', (SELECT count(*) FROM public.jobs), 1);
  PERFORM pg_temp.assert_fails(
    'Customer 2 cannot book for Customer 1',
    format(
      'SELECT public.create_booking(%L, %L, %L, %L, %L)',
      '00000000-0000-4000-8000-000000000001',
      '20000000-0000-4000-8000-000000000001',
      '00000000-0000-4000-8000-000000000101',
      v_slot_1 + interval '3 days',
      'req-spoof'
    )
  );

  -- Switch to RO Tech 1 (Ravi): sees only job_1, executes accept -> inspect -> quote.
  PERFORM pg_temp.set_user('10000000-0000-4000-8000-000000000003');
  PERFORM pg_temp.assert_eq_int('Tech 1 sees only 1 assigned job', (SELECT count(*) FROM public.jobs), 1);
  PERFORM public.transition_job(v_job_1, 'accepted');
  PERFORM public.transition_job(v_job_1, 'inspecting');
  PERFORM public.transition_job(v_job_1, 'quoted', NULL, 72550);
  PERFORM pg_temp.assert_fails(
    'technician cannot approve own quote',
    format('SELECT public.transition_job(%L, %L)', v_job_1, 'approved')
  );

  -- Switch to RO Customer 1 (Aarav): rejects quote -> reopens inspection.
  PERFORM pg_temp.set_user('10000000-0000-4000-8000-000000000005');
  PERFORM public.transition_job(v_job_1, 'inspecting');

  -- Tech 1 re-quotes 70000 paise.
  PERFORM pg_temp.set_user('10000000-0000-4000-8000-000000000003');
  PERFORM public.transition_job(v_job_1, 'quoted', NULL, 70000);

  -- Customer 1 approves quote.
  PERFORM pg_temp.set_user('10000000-0000-4000-8000-000000000005');
  PERFORM public.transition_job(v_job_1, 'approved');

  -- Tech 1 starts and completes service (generates invoice).
  PERFORM pg_temp.set_user('10000000-0000-4000-8000-000000000003');
  PERFORM public.transition_job(v_job_1, 'in_progress');
  PERFORM public.transition_job(v_job_1, 'completed');

  SELECT invoice_number INTO v_invoice FROM public.jobs WHERE id = v_job_1;
  IF v_invoice IS NULL THEN
    RAISE EXCEPTION 'FAIL: invoice_number was not generated on completion';
  END IF;
  RAISE NOTICE 'PASS: invoice generated = %', v_invoice;

  -- Direct transition to paid blocked.
  PERFORM pg_temp.assert_fails(
    'direct transition to paid rejected',
    format('SELECT public.transition_job(%L, %L)', v_job_1, 'paid')
  );

  -- Partial payment 30000 paise.
  PERFORM public.record_job_payment(v_job_1, 30000, 'pay-1', 'upi');
  SELECT status, collected_paise INTO v_job_status, v_collected FROM public.jobs WHERE id = v_job_1;
  PERFORM pg_temp.assert_eq_int('partial payment leaves collected=30000', v_collected, 30000);
  IF v_job_status <> 'completed' THEN
    RAISE EXCEPTION 'FAIL: expected completed after partial payment, got %', v_job_status;
  END IF;

  -- Duplicate payment idempotency key rejected.
  PERFORM pg_temp.assert_fails(
    'duplicate payment idempotency_key rejected',
    format('SELECT public.record_job_payment(%L, 30000, %L, %L)', v_job_1, 'pay-1', 'upi')
  );

  -- Overpayment rejected.
  PERFORM pg_temp.assert_fails(
    'overpayment rejected',
    format('SELECT public.record_job_payment(%L, 50000, %L, %L)', v_job_1, 'pay-2', 'cash')
  );

  -- Final payment 40000 paise marks job paid.
  PERFORM public.record_job_payment(v_job_1, 40000, 'pay-2', 'cash');
  SELECT status, collected_paise INTO v_job_status, v_collected FROM public.jobs WHERE id = v_job_1;
  PERFORM pg_temp.assert_eq_int('final payment leaves collected=70000', v_collected, 70000);
  IF v_job_status <> 'paid' THEN
    RAISE EXCEPTION 'FAIL: expected paid after final payment, got %', v_job_status;
  END IF;

  -- Post-paid payment rejected.
  PERFORM pg_temp.assert_fails(
    'payment after paid rejected',
    format('SELECT public.record_job_payment(%L, 1, %L, %L)', v_job_1, 'pay-3', 'cash')
  );

  -- Platform admin suspends RO business -> owner writes blocked -> admin reactivates.
  PERFORM pg_temp.set_user('10000000-0000-4000-8000-000000000001');
  PERFORM public.toggle_business_active('00000000-0000-4000-8000-000000000001', false);

  PERFORM pg_temp.set_user('10000000-0000-4000-8000-000000000002');
  PERFORM pg_temp.assert_fails(
    'suspended business blocks new bookings',
    format(
      'SELECT public.create_booking(%L, %L, %L, %L, %L)',
      '00000000-0000-4000-8000-000000000001',
      '20000000-0000-4000-8000-000000000001',
      '00000000-0000-4000-8000-000000000101',
      v_slot_1 + interval '5 days',
      'req-suspended'
    )
  );

  PERFORM pg_temp.set_user('10000000-0000-4000-8000-000000000001');
  PERFORM public.toggle_business_active('00000000-0000-4000-8000-000000000001', true);

  PERFORM pg_temp.set_user('10000000-0000-4000-8000-000000000002');
  PERFORM public.create_booking(
    '00000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000001',
    '00000000-0000-4000-8000-000000000101',
    v_slot_1 + interval '5 days',
    'req-restored'
  );
  RAISE NOTICE 'PASS: reactivated business accepts new bookings';
END;
$$;

RESET ROLE;
SELECT 'ALL RLS, AUTH & WORKFLOW ASSERTIONS PASSED' AS result;
