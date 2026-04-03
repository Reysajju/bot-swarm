-- ============================================================
-- Bot Swarm — Row Level Security Policies
-- Migration 002: Multi-tenant isolation
-- ============================================================

-- Enable RLS on ALL tables
ALTER TABLE public.agencies      ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.appointments  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bookings_log  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cost_tracking ENABLE ROW LEVEL SECURITY;

-- ────────────────────────────────────────────────────────────
-- HELPER: Extract tenant ID from JWT or session variable
-- ────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION auth.tenant_id()
RETURNS TEXT AS $$
BEGIN
    RETURN COALESCE(
        -- Method 1: JWT claim (Supabase client SDK / API calls)
        (current_setting('request.jwt.claims', true)::jsonb ->> 'agency_id'),
        -- Method 2: Session variable (n8n service-role with SET LOCAL)
        current_setting('app.current_agency_id', true),
        -- Method 3: API key context
        current_setting('app.api_agency_id', true)
    );
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER;

-- ────────────────────────────────────────────────────────────
-- AGENCIES TABLE POLICIES
-- ────────────────────────────────────────────────────────────

-- Agencies can only read their own record
CREATE POLICY "agencies_tenant_select" ON public.agencies
    FOR SELECT
    USING (agency_id = auth.tenant_id());

-- Agencies can update their own config (but not agency_id, api_key, etc.)
CREATE POLICY "agencies_tenant_update" ON public.agencies
    FOR UPDATE
    USING (agency_id = auth.tenant_id())
    WITH CHECK (agency_id = auth.tenant_id());

-- Only service role can INSERT/DELETE agencies (bypasses RLS)

-- ────────────────────────────────────────────────────────────
-- APPOINTMENTS TABLE POLICIES
-- ────────────────────────────────────────────────────────────

-- Full tenant isolation on appointments
CREATE POLICY "appointments_tenant_select" ON public.appointments
    FOR SELECT
    USING (agency_id = auth.tenant_id());

CREATE POLICY "appointments_tenant_insert" ON public.appointments
    FOR INSERT
    WITH CHECK (agency_id = auth.tenant_id());

CREATE POLICY "appointments_tenant_update" ON public.appointments
    FOR UPDATE
    USING (agency_id = auth.tenant_id())
    WITH CHECK (agency_id = auth.tenant_id());

CREATE POLICY "appointments_tenant_delete" ON public.appointments
    FOR DELETE
    USING (agency_id = auth.tenant_id());

-- ────────────────────────────────────────────────────────────
-- BOOKINGS_LOG TABLE POLICIES
-- ────────────────────────────────────────────────────────────

CREATE POLICY "bookings_log_tenant_select" ON public.bookings_log
    FOR SELECT
    USING (agency_id = auth.tenant_id());

CREATE POLICY "bookings_log_tenant_insert" ON public.bookings_log
    FOR INSERT
    WITH CHECK (agency_id = auth.tenant_id());

-- Logs are immutable — no UPDATE or DELETE policies

-- ────────────────────────────────────────────────────────────
-- COST_TRACKING TABLE POLICIES
-- ────────────────────────────────────────────────────────────

CREATE POLICY "cost_tracking_tenant_select" ON public.cost_tracking
    FOR SELECT
    USING (agency_id = auth.tenant_id());

-- Only service role can INSERT/UPDATE cost tracking (automated rollup)
