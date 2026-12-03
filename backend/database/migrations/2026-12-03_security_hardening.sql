-- TerraAlert: security hardening (2026-12-03)
-- Run in the Supabase SQL Editor AFTER rls_policies.sql. Safe to run more than once.
--
-- Each block says what was wrong and why the fix is safe. Read the blocks you do not understand
-- before running them.

-- ---------------------------------------------------------------
-- 1) alerts: the anon key could change ANY column of ANY alert.
--    RLS policy "Public acknowledge alerts" allows every UPDATE, and Supabase grants UPDATE on
--    public tables to anon by default. So anyone with the public key could change a level or score.
--    Fix: remove the table-wide UPDATE right and allow updating only `acknowledged`.
--    Safe: the website only ever sends { acknowledged: true } (frontend/src/services/supabase.js),
--    and the backend uses the service key.
-- ---------------------------------------------------------------
REVOKE UPDATE ON alerts FROM anon, authenticated;
GRANT UPDATE (acknowledged) ON alerts TO anon, authenticated;

-- ---------------------------------------------------------------
-- 2) Views run with the OWNER's rights, which skips RLS on the tables under them.
--    Supabase's Security Advisor flags this as "Security Definer View".
--    Fix: make the views respect the caller's rights (PostgreSQL 15+, which Supabase uses).
--    The views only return counts, but the advisor should show no errors.
-- ---------------------------------------------------------------
DO $$
BEGIN
    IF to_regclass('public.dashboard_stats') IS NOT NULL THEN
        ALTER VIEW public.dashboard_stats SET (security_invoker = true);
    END IF;
    IF to_regclass('public.prediction_stats') IS NOT NULL THEN
        ALTER VIEW public.prediction_stats SET (security_invoker = true);
    END IF;
END $$;

-- ---------------------------------------------------------------
-- 3) prediction_cache: anon could INSERT and DELETE rows.
--    Nothing in the backend or the app calls this table (the only helper in
--    frontend/src/services/supabase.js is never imported). So the write policies are not needed.
--    Fix: keep RLS on and read-only for anon. If you start using the cache from the website again,
--    re-create the insert policy on purpose.
-- ---------------------------------------------------------------
DO $$
BEGIN
    IF to_regclass('public.prediction_cache') IS NOT NULL THEN
        ALTER TABLE public.prediction_cache ENABLE ROW LEVEL SECURITY;
        DROP POLICY IF EXISTS "Public insert prediction_cache" ON public.prediction_cache;
        DROP POLICY IF EXISTS "Public delete prediction_cache" ON public.prediction_cache;
    END IF;
END $$;

-- ---------------------------------------------------------------
-- 4) delete_old_cache() is a normal function, so PostgREST exposes it at /rpc/delete_old_cache
--    and anyone with the anon key could call it. Only the backend or a scheduled job should.
--    Fix: revoke execute from the public API roles.
-- ---------------------------------------------------------------
DO $$
BEGIN
    IF to_regprocedure('public.delete_old_cache()') IS NOT NULL THEN
        REVOKE EXECUTE ON FUNCTION public.delete_old_cache() FROM PUBLIC, anon, authenticated;
    END IF;
END $$;

SELECT 'Security hardening applied.' AS status;
