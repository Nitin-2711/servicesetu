-- ServiceSetu Phase 2: Row Level Security, Tenant Isolation & Privilege Hardening

-- Helper functions (SECURITY DEFINER with locked search_path)
CREATE OR REPLACE FUNCTION public.is_platform_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
  SELECT COALESCE(
    (SELECT p.is_platform_admin FROM public.profiles p WHERE p.id = auth.uid()),
    false
  );
$$;

CREATE OR REPLACE FUNCTION public.has_business_role(
  p_business_id uuid,
  p_roles public.app_role[]
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.memberships m
    WHERE m.business_id = p_business_id
      AND m.user_id = auth.uid()
      AND m.active = true
      AND m.role = ANY(p_roles)
  );
$$;

CREATE OR REPLACE FUNCTION public.is_business_member(p_business_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
  SELECT public.is_platform_admin() OR EXISTS (
    SELECT 1
    FROM public.memberships m
    WHERE m.business_id = p_business_id
      AND m.user_id = auth.uid()
      AND m.active = true
  );
$$;

CREATE OR REPLACE FUNCTION public.current_customer_id(p_business_id uuid)
RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
  SELECT c.id
  FROM public.customers c
  WHERE c.business_id = p_business_id
    AND c.user_id = auth.uid()
  LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION public.current_technician_id(p_business_id uuid)
RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
  SELECT t.id
  FROM public.technicians t
  WHERE t.business_id = p_business_id
    AND t.user_id = auth.uid()
    AND t.active = true
  LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION public.can_view_job(p_job_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.jobs j
    WHERE j.id = p_job_id
      AND (
        public.is_platform_admin()
        OR public.has_business_role(j.business_id, ARRAY['owner']::public.app_role[])
        OR j.customer_id = public.current_customer_id(j.business_id)
        OR j.technician_id = public.current_technician_id(j.business_id)
      )
  );
$$;

-- Prevent self-escalation to platform admin by authenticated users.
CREATE OR REPLACE FUNCTION public.prevent_profile_admin_escalation()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
BEGIN
  IF NEW.is_platform_admin IS DISTINCT FROM OLD.is_platform_admin THEN
    IF current_user IN ('authenticated', 'anon') AND NOT public.is_platform_admin() THEN
      RAISE EXCEPTION 'Only platform administrators can change admin privileges.'
        USING ERRCODE = '42501';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER profiles_prevent_admin_escalation
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.prevent_profile_admin_escalation();

-- Prevent business owners from toggling business active status directly.
CREATE OR REPLACE FUNCTION public.prevent_non_admin_business_status_change()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
BEGIN
  IF NEW.active IS DISTINCT FROM OLD.active THEN
    IF current_user IN ('authenticated', 'anon') AND NOT public.is_platform_admin() THEN
      RAISE EXCEPTION 'Only platform administrators can suspend or reactivate businesses.'
        USING ERRCODE = '42501';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER businesses_prevent_status_change
  BEFORE UPDATE ON public.businesses
  FOR EACH ROW EXECUTE FUNCTION public.prevent_non_admin_business_status_change();

-- Enable & force RLS on all tenant/domain tables.
ALTER TABLE public.businesses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.businesses FORCE ROW LEVEL SECURITY;
ALTER TABLE public.business_counters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.business_counters FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles FORCE ROW LEVEL SECURITY;
ALTER TABLE public.memberships ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.memberships FORCE ROW LEVEL SECURITY;
ALTER TABLE public.customers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.customers FORCE ROW LEVEL SECURITY;
ALTER TABLE public.services ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.services FORCE ROW LEVEL SECURITY;
ALTER TABLE public.technicians ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.technicians FORCE ROW LEVEL SECURITY;
ALTER TABLE public.jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.jobs FORCE ROW LEVEL SECURITY;
ALTER TABLE public.job_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_events FORCE ROW LEVEL SECURITY;
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments FORCE ROW LEVEL SECURITY;

-- Least-privilege grants: revoke defaults, grant strictly what policies allow.
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC, anon, authenticated;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, anon;

GRANT USAGE ON SCHEMA public TO authenticated, anon;

-- Authenticated reads (filtered by RLS)
GRANT SELECT ON public.businesses TO authenticated;
GRANT UPDATE (name, address, phone, brand_color) ON public.businesses TO authenticated;

GRANT SELECT, UPDATE (full_name, phone, avatar_url) ON public.profiles TO authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON public.memberships TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.customers TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.services TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.technicians TO authenticated;

-- Domain-critical tables: read-only for clients; all mutations must go through RPCs.
GRANT SELECT ON public.jobs TO authenticated;
GRANT SELECT ON public.job_events TO authenticated;
GRANT SELECT ON public.payments TO authenticated;

-- Helper function execution grants
GRANT EXECUTE ON FUNCTION public.is_platform_admin() TO authenticated;
GRANT EXECUTE ON FUNCTION public.has_business_role(uuid, public.app_role[]) TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_business_member(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.current_customer_id(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.current_technician_id(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.can_view_job(uuid) TO authenticated;

-- Businesses policies
CREATE POLICY businesses_select_member_or_admin ON public.businesses
  FOR SELECT TO authenticated
  USING (public.is_business_member(id));

CREATE POLICY businesses_update_owner_or_admin ON public.businesses
  FOR UPDATE TO authenticated
  USING (public.is_platform_admin() OR (active AND public.has_business_role(id, ARRAY['owner']::public.app_role[])))
  WITH CHECK (public.is_platform_admin() OR (active AND public.has_business_role(id, ARRAY['owner']::public.app_role[])));

-- Business counters: no client policies (internal RPCs only).

-- Profiles policies
CREATE POLICY profiles_select_own_or_admin ON public.profiles
  FOR SELECT TO authenticated
  USING (id = auth.uid() OR public.is_platform_admin());

CREATE POLICY profiles_update_own ON public.profiles
  FOR UPDATE TO authenticated
  USING (id = auth.uid())
  WITH CHECK (id = auth.uid());

-- Memberships policies
CREATE POLICY memberships_select_scope ON public.memberships
  FOR SELECT TO authenticated
  USING (
    user_id = auth.uid()
    OR public.is_platform_admin()
    OR public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
  );

CREATE POLICY memberships_insert_owner_or_admin ON public.memberships
  FOR INSERT TO authenticated
  WITH CHECK (
    public.is_platform_admin()
    OR (
      role <> 'admin'
      AND public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
    )
  );

CREATE POLICY memberships_update_owner_or_admin ON public.memberships
  FOR UPDATE TO authenticated
  USING (
    public.is_platform_admin()
    OR (
      role <> 'admin'
      AND public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
    )
  )
  WITH CHECK (
    public.is_platform_admin()
    OR (
      role <> 'admin'
      AND public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
    )
  );

CREATE POLICY memberships_delete_owner_or_admin ON public.memberships
  FOR DELETE TO authenticated
  USING (
    public.is_platform_admin()
    OR (
      role <> 'admin'
      AND public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
    )
  );

-- Customers policies
CREATE POLICY customers_select_scope ON public.customers
  FOR SELECT TO authenticated
  USING (
    public.is_platform_admin()
    OR public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
    OR user_id = auth.uid()
    OR EXISTS (
      SELECT 1
      FROM public.jobs j
      WHERE j.business_id = customers.business_id
        AND j.customer_id = customers.id
        AND j.technician_id = public.current_technician_id(customers.business_id)
    )
  );

CREATE POLICY customers_insert_owner ON public.customers
  FOR INSERT TO authenticated
  WITH CHECK (
    public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
    AND EXISTS (SELECT 1 FROM public.businesses b WHERE b.id = business_id AND b.active)
  );

CREATE POLICY customers_update_owner_or_self ON public.customers
  FOR UPDATE TO authenticated
  USING (
    (public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
      AND EXISTS (SELECT 1 FROM public.businesses b WHERE b.id = business_id AND b.active))
    OR user_id = auth.uid()
  )
  WITH CHECK (
    (public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
      AND EXISTS (SELECT 1 FROM public.businesses b WHERE b.id = business_id AND b.active))
    OR user_id = auth.uid()
  );

CREATE POLICY customers_delete_owner ON public.customers
  FOR DELETE TO authenticated
  USING (
    public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
    AND EXISTS (SELECT 1 FROM public.businesses b WHERE b.id = business_id AND b.active)
  );

-- Services policies
CREATE POLICY services_select_member_or_admin ON public.services
  FOR SELECT TO authenticated
  USING (public.is_business_member(business_id));

CREATE POLICY services_insert_owner ON public.services
  FOR INSERT TO authenticated
  WITH CHECK (
    public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
    AND EXISTS (SELECT 1 FROM public.businesses b WHERE b.id = business_id AND b.active)
  );

CREATE POLICY services_update_owner ON public.services
  FOR UPDATE TO authenticated
  USING (
    public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
    AND EXISTS (SELECT 1 FROM public.businesses b WHERE b.id = business_id AND b.active)
  )
  WITH CHECK (
    public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
    AND EXISTS (SELECT 1 FROM public.businesses b WHERE b.id = business_id AND b.active)
  );

CREATE POLICY services_delete_owner ON public.services
  FOR DELETE TO authenticated
  USING (
    public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
    AND EXISTS (SELECT 1 FROM public.businesses b WHERE b.id = business_id AND b.active)
  );

-- Technicians policies
CREATE POLICY technicians_select_scope ON public.technicians
  FOR SELECT TO authenticated
  USING (
    public.is_platform_admin()
    OR public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
    OR user_id = auth.uid()
    OR EXISTS (
      SELECT 1
      FROM public.jobs j
      WHERE j.business_id = technicians.business_id
        AND j.technician_id = technicians.id
        AND j.customer_id = public.current_customer_id(technicians.business_id)
    )
  );

CREATE POLICY technicians_insert_owner ON public.technicians
  FOR INSERT TO authenticated
  WITH CHECK (
    public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
    AND EXISTS (SELECT 1 FROM public.businesses b WHERE b.id = business_id AND b.active)
  );

CREATE POLICY technicians_update_owner ON public.technicians
  FOR UPDATE TO authenticated
  USING (
    public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
    AND EXISTS (SELECT 1 FROM public.businesses b WHERE b.id = business_id AND b.active)
  )
  WITH CHECK (
    public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
    AND EXISTS (SELECT 1 FROM public.businesses b WHERE b.id = business_id AND b.active)
  );

CREATE POLICY technicians_delete_owner ON public.technicians
  FOR DELETE TO authenticated
  USING (
    public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
    AND EXISTS (SELECT 1 FROM public.businesses b WHERE b.id = business_id AND b.active)
  );

-- Jobs policies (SELECT only; mutations go through validated RPCs)
CREATE POLICY jobs_select_scope ON public.jobs
  FOR SELECT TO authenticated
  USING (
    public.is_platform_admin()
    OR public.has_business_role(business_id, ARRAY['owner']::public.app_role[])
    OR customer_id = public.current_customer_id(business_id)
    OR technician_id = public.current_technician_id(business_id)
  );

-- Job events policies (SELECT only; mutations go through validated RPCs)
CREATE POLICY job_events_select_scope ON public.job_events
  FOR SELECT TO authenticated
  USING (public.can_view_job(job_id));

-- Payments policies (SELECT only; mutations go through validated RPCs)
CREATE POLICY payments_select_scope ON public.payments
  FOR SELECT TO authenticated
  USING (public.can_view_job(job_id));
