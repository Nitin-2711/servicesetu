-- ServiceSetu Phase 2: Initial Multi-Tenant Schema
-- Money is stored strictly as integer paise (BIGINT).
-- Composite foreign keys enforce tenant integrity at the database level.

CREATE TYPE public.app_role AS ENUM ('owner', 'technician', 'customer', 'admin');

CREATE TYPE public.job_status AS ENUM (
  'requested',
  'confirmed',
  'assigned',
  'accepted',
  'inspecting',
  'quoted',
  'approved',
  'in_progress',
  'completed',
  'paid',
  'cancelled'
);

CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

CREATE TABLE public.businesses (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slug text NOT NULL UNIQUE CHECK (slug ~ '^[a-z0-9]+(?:-[a-z0-9]+)*$'),
  name text NOT NULL CHECK (char_length(btrim(name)) > 0),
  kind text NOT NULL CHECK (char_length(btrim(kind)) > 0),
  address text NOT NULL CHECK (char_length(btrim(address)) > 0),
  phone text NOT NULL CHECK (phone ~ '^[6-9][0-9]{9}$'),
  brand_color text NOT NULL DEFAULT '#047857' CHECK (brand_color ~ '^#[0-9a-fA-F]{6}$'),
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TRIGGER businesses_updated_at
  BEFORE UPDATE ON public.businesses
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

CREATE TABLE public.business_counters (
  business_id uuid PRIMARY KEY REFERENCES public.businesses(id) ON DELETE CASCADE,
  next_job_number integer NOT NULL DEFAULT 1001 CHECK (next_job_number > 0),
  next_invoice_number integer NOT NULL DEFAULT 1 CHECK (next_invoice_number > 0),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TRIGGER business_counters_updated_at
  BEFORE UPDATE ON public.business_counters
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

CREATE TABLE public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name text NOT NULL DEFAULT '' CHECK (char_length(full_name) <= 160),
  phone text CHECK (phone IS NULL OR phone ~ '^[6-9][0-9]{9}$'),
  avatar_url text,
  is_platform_admin boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TRIGGER profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

CREATE TABLE public.memberships (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role public.app_role NOT NULL,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, user_id)
);

CREATE INDEX memberships_user_id_idx ON public.memberships (user_id);
CREATE INDEX memberships_business_role_idx ON public.memberships (business_id, role);

CREATE TRIGGER memberships_updated_at
  BEFORE UPDATE ON public.memberships
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

CREATE TABLE public.customers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  user_id uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  name text NOT NULL CHECK (char_length(btrim(name)) > 0),
  phone text NOT NULL CHECK (phone ~ '^[6-9][0-9]{9}$'),
  area text NOT NULL CHECK (char_length(btrim(area)) > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, phone),
  UNIQUE (business_id, id)
);

CREATE INDEX customers_user_id_idx ON public.customers (user_id) WHERE user_id IS NOT NULL;
CREATE UNIQUE INDEX customers_business_user_uidx
  ON public.customers (business_id, user_id)
  WHERE user_id IS NOT NULL;

CREATE TRIGGER customers_updated_at
  BEFORE UPDATE ON public.customers
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

CREATE TABLE public.services (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  name text NOT NULL CHECK (char_length(btrim(name)) > 0),
  description text NOT NULL CHECK (char_length(btrim(description)) > 0),
  price_paise bigint NOT NULL CHECK (price_paise > 0),
  duration_minutes integer NOT NULL CHECK (duration_minutes BETWEEN 15 AND 480),
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, id)
);

CREATE INDEX services_business_active_idx ON public.services (business_id, active);

CREATE TRIGGER services_updated_at
  BEFORE UPDATE ON public.services
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

CREATE TABLE public.technicians (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  user_id uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  name text NOT NULL CHECK (char_length(btrim(name)) > 0),
  specialty text NOT NULL CHECK (char_length(btrim(specialty)) > 0),
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, id)
);

CREATE INDEX technicians_user_id_idx ON public.technicians (user_id) WHERE user_id IS NOT NULL;
CREATE UNIQUE INDEX technicians_business_user_uidx
  ON public.technicians (business_id, user_id)
  WHERE user_id IS NOT NULL;

CREATE TRIGGER technicians_updated_at
  BEFORE UPDATE ON public.technicians
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

CREATE TABLE public.jobs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL UNIQUE,
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  customer_id uuid NOT NULL,
  service_id uuid NOT NULL,
  technician_id uuid,
  scheduled_at timestamptz NOT NULL,
  duration_minutes integer NOT NULL CHECK (duration_minutes BETWEEN 15 AND 480),
  amount_paise bigint NOT NULL CHECK (amount_paise > 0),
  collected_paise bigint NOT NULL DEFAULT 0 CHECK (collected_paise >= 0 AND collected_paise <= amount_paise),
  status public.job_status NOT NULL DEFAULT 'requested',
  invoice_number text,
  paid_at timestamptz,
  idempotency_key text,
  created_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, id),
  UNIQUE (business_id, invoice_number),
  UNIQUE (business_id, idempotency_key),
  FOREIGN KEY (business_id, customer_id) REFERENCES public.customers(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, service_id) REFERENCES public.services(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, technician_id) REFERENCES public.technicians(business_id, id) ON DELETE RESTRICT
);

CREATE INDEX jobs_business_status_idx ON public.jobs (business_id, status);
CREATE INDEX jobs_business_scheduled_idx ON public.jobs (business_id, scheduled_at);
CREATE INDEX jobs_business_customer_idx ON public.jobs (business_id, customer_id);
CREATE INDEX jobs_business_technician_idx ON public.jobs (business_id, technician_id);

CREATE TRIGGER jobs_updated_at
  BEFORE UPDATE ON public.jobs
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

CREATE TABLE public.job_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  job_id uuid NOT NULL,
  actor_id uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  message text NOT NULL CHECK (char_length(btrim(message)) > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (business_id, job_id) REFERENCES public.jobs(business_id, id) ON DELETE CASCADE
);

CREATE INDEX job_events_job_idx ON public.job_events (job_id, created_at);
CREATE INDEX job_events_business_idx ON public.job_events (business_id);

CREATE TABLE public.payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  job_id uuid NOT NULL,
  amount_paise bigint NOT NULL CHECK (amount_paise > 0),
  method text NOT NULL DEFAULT 'cash' CHECK (method IN ('cash', 'upi', 'card', 'bank_transfer')),
  recorded_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  idempotency_key text NOT NULL CHECK (char_length(btrim(idempotency_key)) > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, idempotency_key),
  FOREIGN KEY (business_id, job_id) REFERENCES public.jobs(business_id, id) ON DELETE RESTRICT
);

CREATE INDEX payments_job_idx ON public.payments (job_id, created_at);
CREATE INDEX payments_business_idx ON public.payments (business_id);

-- Auto-create profile row when a new auth user signs up.
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data ->> 'full_name', '')
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
