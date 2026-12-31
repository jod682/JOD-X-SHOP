-- JOD X SHOP admin authentication hardening (2026-12-31)
-- Production Neon Auth is configured separately:
--   email/password authentication disabled; sign-up disabled.
--   Google OAuth remains enabled as the only configured interactive sign-in provider.
--
-- Defense in depth: the database only recognizes the verified, unbanned owner
-- identity as Admin. Admin UI visibility is not an authorization boundary.

CREATE OR REPLACE FUNCTION jod_app.is_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'pg_catalog', 'neon_auth'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM neon_auth."user" AS u
    WHERE u.id = auth.uid()
      AND lower(u.email) = 'mojumdershahin040@gmail.com'
      AND u."emailVerified" IS TRUE
      AND COALESCE(u.banned, false) IS FALSE
      AND (u."banExpires" IS NULL OR u."banExpires" <= now())
  );
$function$;
