#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PG_BIN="/opt/homebrew/opt/postgresql@14/bin"
if [[ ! -x "$PG_BIN/initdb" ]]; then
  PG_BIN="$(dirname "$(command -v initdb)")"
fi

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/servicesetu_pg_test.XXXXXX")"
PORT=55432

cleanup() {
  if [[ -f "$TMP_DIR/data/postmaster.pid" ]]; then
    "$PG_BIN/pg_ctl" -D "$TMP_DIR/data" -m fast stop >/dev/null 2>&1 || true
  fi
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

"$PG_BIN/initdb" -D "$TMP_DIR/data" -U postgres --auth=trust >/dev/null
"$PG_BIN/pg_ctl" -D "$TMP_DIR/data" -l "$TMP_DIR/postgres.log" -o "-p $PORT -k $TMP_DIR" start >/dev/null

PSQL="$PG_BIN/psql -h $TMP_DIR -p $PORT -U postgres -v ON_ERROR_STOP=1"

$PSQL -c "CREATE DATABASE servicesetu_test;" >/dev/null

# Minimal Supabase auth schema shim for standalone PostgreSQL validation.
$PSQL -d servicesetu_test <<'SQL'
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN
    CREATE ROLE anon NOLOGIN NOINHERIT;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN
    CREATE ROLE authenticated NOLOGIN NOINHERIT;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
    CREATE ROLE service_role NOLOGIN NOINHERIT BYPASSRLS;
  END IF;
END;
$$;

CREATE SCHEMA IF NOT EXISTS auth;
CREATE TABLE IF NOT EXISTS auth.users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email text UNIQUE,
  raw_user_meta_data jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE OR REPLACE FUNCTION auth.uid()
RETURNS uuid
LANGUAGE sql
STABLE
AS $$
  SELECT nullif(current_setting('request.jwt.claim.sub', true), '')::uuid;
$$;
GRANT USAGE ON SCHEMA auth TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION auth.uid() TO anon, authenticated, service_role;
SQL

echo "Applying migrations..."
for file in "$ROOT_DIR"/supabase/migrations/*.sql; do
  echo "  -> $(basename "$file")"
  $PSQL -d servicesetu_test -f "$file" >/dev/null
done

echo "Applying seed.sql..."
$PSQL -d servicesetu_test -f "$ROOT_DIR/supabase/seed.sql" >/dev/null

echo "Running RLS, auth & workflow tests..."
$PSQL -d servicesetu_test -f "$ROOT_DIR/supabase/tests/rls_and_workflow_test.sql"
