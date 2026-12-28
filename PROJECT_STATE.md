# ServiceSetu — Project State

## Completed Phases (Verified Locally)

### Phase 1 — Local Demo Foundation
- Single Flutter app for Android, iOS, and Web; feature-first architecture.
- Local-only fictional Indian demo data (`Bareilly RO Care`, `City AC Services`), 4 roles (`Owner`, `Technician`, `Customer`, `Platform admin`).
- Money stored as integer paise; explicit `--dart-define=APP_MODE=demo` guard; responsive 360–1440px layouts, dark mode, Hindi/English navigation.

### Phase 2 — Supabase Schema, RLS, RPCs & Auth Layer
- [config.toml](supabase/config.toml), [seed.sql](supabase/seed.sql)
- [20261228000001_initial_schema.sql](supabase/migrations/20261228000001_initial_schema.sql): multi-tenant tables, `bigint` paise money fields, composite tenant foreign keys, `business_counters`, `updated_at` and `auth.users` → `profiles` triggers.
- [20261228000002_rls_and_auth.sql](supabase/migrations/20261228000002_rls_and_auth.sql): `ENABLE`/`FORCE ROW LEVEL SECURITY` on all tables, least-privilege grants, `SECURITY DEFINER` helpers with locked `search_path`, privilege-escalation triggers.
- [20261228000003_domain_rpcs.sql](supabase/migrations/20261228000003_domain_rpcs.sql): server-side validated `create_booking`, `transition_job`, `record_job_payment`, `reschedule_job`, `toggle_business_active` RPCs (with `COALESCE` NULL-role hardening).
- [environment.dart](lib/core/config/environment.dart), [auth_models.dart](lib/features/auth/auth_models.dart), [auth_repository.dart](lib/features/auth/auth_repository.dart), [auth_controller.dart](lib/features/auth/auth_controller.dart), [sign_in_page.dart](lib/features/auth/sign_in_page.dart), [production_bootstrap.dart](lib/app/production_bootstrap.dart), [main.dart](lib/main.dart): fail-closed auth shell & environment guard.

### Phase 3 — Customer, Booking, Calendar, Service & Technician Workflows
- [models.dart](lib/shared/domain/models.dart), [demo_store.dart](lib/shared/data/demo_store.dart): `copyWith`, `active` flags (`Service`, `Technician`), `updateCustomer`, `updateService`, `toggleServiceActive`, `updateTechnician`, `toggleTechnicianActive`, `isTechnicianAvailableForJob`.
- [customers_page.dart](lib/features/customers/customers_page.dart), [services_page.dart](lib/features/services/services_page.dart), [team_page.dart](lib/features/employees/team_page.dart), [job_detail.dart](lib/features/jobs/job_detail.dart), [booking_form.dart](lib/features/bookings/booking_form.dart), [bookings_calendar.dart](lib/features/bookings/bookings_calendar.dart), [bookings_page.dart](lib/features/bookings/bookings_page.dart): full edit/pause flows, booking prefill, smart technician slot availability dialog, and responsive **List / Calendar** view.

### Phase 4 — Approvals, Attachments & Failure Recovery
- Added `JobAttachment` and `quoteNote` on `Job`; `addJobAttachment` (owner/technician guarded) and `transition(..., quoteNote: ...)` with inline display inside [job_detail.dart](lib/features/jobs/job_detail.dart).
- Verified quote rejection → re-quote → approval transitions and role/tenant rejection guards.

### Phase 5 — Inventory, Invoicing, Payments, Expenses, AMC & Reporting
- Added `InventoryItem`, `Expense`, `AmcContract`, `PaymentEntry` models and fictional per-tenant seed records in [demo_seed.dart](lib/shared/data/demo_seed.dart).
- Added atomic, idempotent mutations in [demo_store.dart](lib/shared/data/demo_store.dart): `addInventoryItem`, `adjustInventoryStock`, `consumePartForJob`, `recordPayment(..., method: ...)`, `addExpense`, `addAmcContract`, `renewAmcContract`, `toggleAmcContract`.
- Upgraded [reports_page.dart](lib/features/reports/reports_page.dart) into a feature-flagged hub (**Summary** with net profit + CSV copy, **Inventory**, **Expenses**, **AMC**, **Payments** ledger).
- Connected [dashboard_page.dart](lib/features/dashboard/dashboard_page.dart) low-stock and active-AMC cards to live tenant state.

### Phase 6 — Super Admin, Subscriptions, Branding, Feature Flags & Notifications
- Added `SubscriptionPlan` (`starter`, `growth`, `pro`), `FeatureFlag` (`inventory`, `expenses`, `amc`, `exports`), `AuditEntry`, and `AppNotification`.
- Admin-only `setBusinessPlan`, `toggleFeatureFlag`, and audited `toggleBusiness` in [demo_store.dart](lib/shared/data/demo_store.dart).
- Upgraded [platform_page.dart](lib/features/super_admin/platform_page.dart) with MRR summary, per-business plan selector, feature flag chips, suspend/reactivate, and audit log.
- Upgraded [app_shell.dart](lib/app/app_shell.dart) notifications dialog with live tenant notifications and **Mark all read**.

## Phase 7 — Verification Audit
- `dart format --output=none --set-exit-if-changed lib test integration_test` — passed (39 files, 0 changed).
- `flutter analyze` — no issues found.
- `flutter test` — 33/33 passed (including 360–1440px responsive sweeps, dark Hindi shell, auth gate, E2E workflows, and Phases 4–6 domain & UI tests).
- `bash tool/verify_supabase_sql.sh` (PostgreSQL 14.24 + `auth` shim) — **PASSED** (`ALL RLS, AUTH & WORKFLOW ASSERTIONS PASSED`).
- `flutter build web --dart-define=APP_MODE=demo` — **PASSED** (`build/web`, 24.5s; Wasm dry run succeeded).

## Release Blockers / Untested Work (Not Claimed)
- **Live Supabase backend**: Docker daemon is not running locally, so `supabase start` / GoTrue JWT HTTP stack was not exercised; migrations and RLS were validated against standalone PostgreSQL 14.24 with an `auth` schema shim.
- **Production SDK wiring**: `supabase_flutter` is not yet added/bound; `APP_MODE=production` uses the fail-closed `UnconfiguredAuthRepository`.
- **External integrations**: Real Razorpay payments, remote file storage uploads for attachments, SMS/WhatsApp/push notification delivery, and production deployment are not implemented or tested.
- **Android/iOS native builds**: Not built in this audit session; only Web (`build/web`) and widget/unit tests were run.
- **No git push or production deployment performed.**
