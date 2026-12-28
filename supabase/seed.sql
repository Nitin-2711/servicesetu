-- Fictional local-only seed data for Supabase local development.
-- Never run against production environments.

INSERT INTO public.businesses (id, slug, name, kind, address, phone, brand_color, active)
VALUES
  ('00000000-0000-4000-8000-000000000001', 'bareilly-ro-care', 'Bareilly RO Care', 'RO service', 'Civil Lines, Bareilly, Uttar Pradesh', '9876500101', '#047857', true),
  ('00000000-0000-4000-8000-000000000002', 'city-ac-services', 'City AC Services', 'AC repair', 'Rajendra Nagar, Bareilly, Uttar Pradesh', '9876500202', '#0369a1', true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.business_counters (business_id, next_job_number, next_invoice_number)
VALUES
  ('00000000-0000-4000-8000-000000000001', 1050, 1),
  ('00000000-0000-4000-8000-000000000002', 1050, 1)
ON CONFLICT (business_id) DO NOTHING;

INSERT INTO public.services (id, business_id, name, description, price_paise, duration_minutes)
VALUES
  ('00000000-0000-4000-8000-000000000101', '00000000-0000-4000-8000-000000000001', 'RO general service', 'Filter cleaning, water quality check and complete inspection.', 49900, 60),
  ('00000000-0000-4000-8000-000000000102', '00000000-0000-4000-8000-000000000001', 'Filter replacement', 'Fresh filters, fitting and water quality testing.', 149900, 90),
  ('00000000-0000-4000-8000-000000000201', '00000000-0000-4000-8000-000000000002', 'AC deep cleaning', 'Indoor and outdoor unit cleaning with performance check.', 69900, 90),
  ('00000000-0000-4000-8000-000000000202', '00000000-0000-4000-8000-000000000002', 'AC repair visit', 'Diagnosis and repair estimate for cooling or electrical faults.', 39900, 60)
ON CONFLICT (id) DO NOTHING;
