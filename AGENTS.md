# ServiceSetu
- One Flutter app for Android, iOS and Web; feature-first modules.
- Phase 1 is local, fictional demo data only. Never silently enable demo in production.
- Keep UI separate from domain transitions and repository state. Store money as integer paise.
- Tenant-scope every operation. Future production authorization must use Supabase RLS and server validation, never UI roles alone.
- No privileged keys, real payment calls, deployments, paid actions or git push without explicit authorization.
- Expose only working navigation. Preserve accessible mobile/tablet/desktop layouts.
- Run dart format, flutter analyze, flutter test and flutter build web at phase completion.
- Update PROJECT_STATE.md with verified progress and remaining work. Do not claim untested integrations.
