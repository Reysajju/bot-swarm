-- ============================================================
-- Bot Swarm — Helper Functions
-- Migration 004: Encryption, API key, and utility functions
-- ============================================================

-- ────────────────────────────────────────────────────────────
-- SET TENANT CONTEXT (used by n8n before queries)
-- ────────────────────────────────────────────────────────────
-- n8n calls this before any tenant-scoped query:
--   SELECT set_tenant_context('acme_dental_001');
--   SELECT * FROM appointments; -- RLS filters automatically

CREATE OR REPLACE FUNCTION public.set_tenant_context(p_agency_id TEXT)
RETURNS VOID AS $$
BEGIN
    PERFORM set_config('app.current_agency_id', p_agency_id, true); -- true = local to transaction
END;
$$ LANGUAGE plpgsql;

-- ────────────────────────────────────────────────────────────
-- GENERATE API KEY (for agency cloud API access)
-- ────────────────────────────────────────────────────────────
-- Returns: { key: 'libr_abc12345...full_key', prefix: 'libr_abc1', hash: 'bcrypt_hash' }
-- The full key is shown to the agency ONCE. We store only the hash.

CREATE OR REPLACE FUNCTION public.generate_api_key(p_agency_id TEXT)
RETURNS JSONB AS $$
DECLARE
    v_raw_key TEXT;
    v_prefix TEXT;
    v_hash TEXT;
BEGIN
    -- Generate a 32-byte random key with prefix
    v_raw_key := 'libr_' || encode(gen_random_bytes(32), 'hex');
    v_prefix := substring(v_raw_key from 1 for 13);  -- 'libr_' + 8 hex chars
    v_hash := crypt(v_raw_key, gen_salt('bf', 10));

    -- Store hash and prefix
    UPDATE public.agencies
    SET api_key_hash = v_hash,
        api_key_prefix = v_prefix
    WHERE agency_id = p_agency_id;

    RETURN jsonb_build_object(
        'key', v_raw_key,
        'prefix', v_prefix
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ────────────────────────────────────────────────────────────
-- VERIFY API KEY
-- ────────────────────────────────────────────────────────────
-- Used by webhook router to authenticate API requests from agencies

CREATE OR REPLACE FUNCTION public.verify_api_key(p_api_key TEXT)
RETURNS TABLE(agency_id TEXT, business_name TEXT, vertical TEXT) AS $$
BEGIN
    RETURN QUERY
    SELECT a.agency_id, a.business_name, a.vertical
    FROM public.agencies a
    WHERE a.api_key_prefix = substring(p_api_key from 1 for 13)
      AND a.api_key_hash = crypt(p_api_key, a.api_key_hash)
      AND a.is_active = true;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ────────────────────────────────────────────────────────────
-- GET DAILY BOOKING COUNT (for max_daily_bookings enforcement)
-- ────────────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.get_daily_booking_count(
    p_agency_id TEXT,
    p_date DATE
)
RETURNS INT AS $$
    SELECT COUNT(*)::INT
    FROM public.appointments
    WHERE agency_id = p_agency_id
      AND appointment_date = p_date
      AND status = 'confirmed';
$$ LANGUAGE sql STABLE;

-- ────────────────────────────────────────────────────────────
-- CHECK SLOT AVAILABLE (atomic check for race condition prevention)
-- ────────────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.check_slot_available(
    p_agency_id TEXT,
    p_start_time TIMESTAMPTZ,
    p_end_time TIMESTAMPTZ
)
RETURNS BOOLEAN AS $$
    SELECT NOT EXISTS (
        SELECT 1
        FROM public.appointments
        WHERE agency_id = p_agency_id
          AND status = 'confirmed'
          AND appointment_time < p_end_time
          AND appointment_end_time > p_start_time
    );
$$ LANGUAGE sql STABLE;

-- ────────────────────────────────────────────────────────────
-- BOOK APPOINTMENT (atomic — check + insert in one transaction)
-- ────────────────────────────────────────────────────────────
-- Returns the new appointment ID if successful, NULL if slot taken

CREATE OR REPLACE FUNCTION public.book_appointment_atomic(
    p_agency_id TEXT,
    p_customer_name TEXT,
    p_customer_phone TEXT,
    p_customer_email TEXT,
    p_appointment_date DATE,
    p_start_time TIMESTAMPTZ,
    p_end_time TIMESTAMPTZ,
    p_service_type TEXT DEFAULT NULL,
    p_booked_via TEXT DEFAULT 'voice_ai',
    p_notes TEXT DEFAULT NULL
)
RETURNS UUID AS $$
DECLARE
    v_appointment_id UUID;
    v_max_bookings INT;
    v_current_count INT;
BEGIN
    -- Check max daily bookings limit
    SELECT max_daily_bookings INTO v_max_bookings
    FROM public.agencies WHERE agency_id = p_agency_id;

    v_current_count := public.get_daily_booking_count(p_agency_id, p_appointment_date);

    IF v_current_count >= v_max_bookings THEN
        RAISE EXCEPTION 'Daily booking limit reached for agency %', p_agency_id;
    END IF;

    -- Attempt insert — the EXCLUDE constraint prevents double-booking
    INSERT INTO public.appointments (
        agency_id, customer_name, customer_phone, customer_email,
        appointment_date, appointment_time, appointment_end_time,
        service_type, booked_via, notes, status
    ) VALUES (
        p_agency_id, p_customer_name, p_customer_phone, p_customer_email,
        p_appointment_date, p_start_time, p_end_time,
        p_service_type, p_booked_via, p_notes, 'confirmed'
    )
    RETURNING id INTO v_appointment_id;

    RETURN v_appointment_id;
EXCEPTION
    WHEN exclusion_violation THEN
        -- Slot was taken by a concurrent booking
        RETURN NULL;
END;
$$ LANGUAGE plpgsql;
