-- ============================================================
-- Bot Swarm — Core Database Schema
-- Migration 001: Core tables for multi-tenant booking system
-- ============================================================

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "btree_gist";  -- Required for EXCLUDE constraint

-- ────────────────────────────────────────────────────────────
-- AGENCIES (tenants) — each agency is a separate customer
-- ────────────────────────────────────────────────────────────
CREATE TABLE public.agencies (
    agency_id           TEXT PRIMARY KEY,                                -- e.g., 'acme_dental_001'
    business_name       TEXT NOT NULL,
    vertical            TEXT NOT NULL CHECK (vertical IN (
                            'dental', 'plumbing', 'restaurant',
                            'medical', 'salon', 'legal',
                            'consulting', 'other'
                        )),
    contact_name        TEXT NOT NULL,
    contact_email       TEXT NOT NULL,
    timezone            TEXT NOT NULL DEFAULT 'America/New_York',

    -- Scheduling config
    booking_window_days     INT NOT NULL DEFAULT 14 CHECK (booking_window_days BETWEEN 1 AND 90),
    slot_duration_minutes   INT NOT NULL DEFAULT 60 CHECK (slot_duration_minutes BETWEEN 15 AND 480),
    operating_hours         JSONB NOT NULL DEFAULT '{
        "mon": {"start": "09:00", "end": "17:00"},
        "tue": {"start": "09:00", "end": "17:00"},
        "wed": {"start": "09:00", "end": "17:00"},
        "thu": {"start": "09:00", "end": "17:00"},
        "fri": {"start": "09:00", "end": "17:00"}
    }'::jsonb,
    max_daily_bookings      INT DEFAULT 20 CHECK (max_daily_bookings > 0),
    service_types           JSONB DEFAULT '[]'::jsonb,   -- ["cleaning","checkup","consultation"]
    custom_bot_instructions TEXT,                         -- Free-text from onboarding form
    custom_greeting         TEXT,                         -- Custom first message for Vapi

    -- Google Calendar integration
    gcal_calendar_id                TEXT,
    gcal_token_encrypted            TEXT,                 -- AES-256-GCM encrypted access token
    gcal_refresh_token_encrypted    TEXT,                 -- AES-256-GCM encrypted refresh token
    gcal_token_iv                   TEXT,                 -- IV for decryption
    token_expires_at                TIMESTAMPTZ,

    -- Notification preferences (NO SMS — email or webhook only)
    notification_mode   TEXT NOT NULL DEFAULT 'platform_email' CHECK (
                            notification_mode IN ('platform_email', 'custom_webhook', 'custom_email')
                        ),

    -- Custom webhook (if notification_mode = 'custom_webhook')
    custom_webhook_url      TEXT,
    custom_webhook_secret   TEXT,                         -- HMAC secret for signing payloads to their webhook
    custom_webhook_events   JSONB DEFAULT '["booking_created","booking_cancelled","reminder"]'::jsonb,

    -- Custom email SMTP (if notification_mode = 'custom_email')
    custom_email_smtp_host          TEXT,
    custom_email_smtp_port          INT DEFAULT 587,
    custom_email_smtp_user          TEXT,
    custom_email_smtp_pass_encrypted TEXT,                -- AES-256-GCM encrypted
    custom_email_from               TEXT,

    -- Platform email (if notification_mode = 'platform_email')
    platform_email_from     TEXT DEFAULT 'bookings@yourdomain.com',

    -- Email templates (Mustache/Handlebars syntax)
    email_confirmation_template TEXT DEFAULT 'Hi {{customer_name}},

Your appointment at {{business_name}} is confirmed!

📅 Date: {{appointment_date}}
🕐 Time: {{appointment_time}}
📋 Service: {{service_type}}

Need to cancel or reschedule? Reply to this email or call us.

Best regards,
{{business_name}} Team',

    email_reminder_template TEXT DEFAULT 'Hi {{customer_name}},

This is a friendly reminder about your appointment tomorrow:

📅 Date: {{appointment_date}}
🕐 Time: {{appointment_time}}
📋 Service: {{service_type}}

See you soon!

Best regards,
{{business_name}} Team',

    -- Vapi integration
    vapi_assistant_id   TEXT,
    vapi_phone_number   TEXT,

    -- API access for agencies (cloud API)
    api_key_hash        TEXT,                            -- bcrypt hash of agency's API key
    api_key_prefix      TEXT,                            -- First 8 chars for identification (e.g., "bswm_abc1")

    -- Status
    is_active               BOOLEAN NOT NULL DEFAULT TRUE,
    onboarding_completed    BOOLEAN NOT NULL DEFAULT FALSE,

    -- Timestamps
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ────────────────────────────────────────────────────────────
-- APPOINTMENTS — booked via voice AI or API
-- ────────────────────────────────────────────────────────────
CREATE TABLE public.appointments (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    agency_id           TEXT NOT NULL REFERENCES public.agencies(agency_id) ON DELETE CASCADE,

    -- Customer info
    customer_name       TEXT NOT NULL,
    customer_phone      TEXT,
    customer_email      TEXT,

    -- Appointment details
    appointment_date    DATE NOT NULL,
    appointment_time    TIMESTAMPTZ NOT NULL,
    appointment_end_time TIMESTAMPTZ NOT NULL,
    service_type        TEXT,
    status              TEXT NOT NULL DEFAULT 'confirmed' CHECK (
                            status IN ('confirmed', 'cancelled', 'completed', 'no_show')
                        ),

    -- Google Calendar sync
    gcal_event_id       TEXT,

    -- Metadata
    cancellation_reason TEXT,
    notes               TEXT,
    booked_via          TEXT NOT NULL DEFAULT 'voice_ai' CHECK (
                            booked_via IN ('voice_ai', 'api', 'manual', 'web_form')
                        ),

    -- Timestamps
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- PREVENT DOUBLE-BOOKING at the database level
    -- This constraint ensures no two confirmed appointments overlap
    -- for the same agency. Even if two voice calls book simultaneously,
    -- only one INSERT will succeed.
    CONSTRAINT no_overlapping_appointments EXCLUDE USING gist (
        agency_id WITH =,
        tstzrange(appointment_time, appointment_end_time) WITH &&
    ) WHERE (status = 'confirmed')
);

-- ────────────────────────────────────────────────────────────
-- BOOKINGS_LOG — observability & audit trail
-- ────────────────────────────────────────────────────────────
CREATE TABLE public.bookings_log (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    agency_id       TEXT NOT NULL,
    customer_phone  TEXT,
    action          TEXT NOT NULL CHECK (action IN (
                        'check_availability', 'book_attempt', 'book_success', 'book_failed',
                        'cancel_attempt', 'cancel_success', 'cancel_failed',
                        'email_sent', 'email_failed',
                        'webhook_relayed', 'webhook_relay_failed',
                        'token_refresh', 'token_refresh_failed',
                        'webhook_received', 'webhook_auth_failed',
                        'gcal_sync', 'gcal_sync_failed',
                        'vapi_call_start', 'vapi_call_end',
                        'onboarding_started', 'onboarding_completed',
                        'api_call'
                    )),
    payload         JSONB,
    status          TEXT NOT NULL DEFAULT 'info' CHECK (
                        status IN ('info', 'success', 'warning', 'error')
                    ),
    error_message   TEXT,
    latency_ms      INT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ────────────────────────────────────────────────────────────
-- COST_TRACKING — per-agency cost monitoring for margins
-- ────────────────────────────────────────────────────────────
CREATE TABLE public.cost_tracking (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    agency_id       TEXT NOT NULL REFERENCES public.agencies(agency_id) ON DELETE CASCADE,
    period_start    DATE NOT NULL,
    period_end      DATE NOT NULL,

    -- Usage metrics
    vapi_minutes        DECIMAL(10,2) DEFAULT 0,
    vapi_cost           DECIMAL(10,2) DEFAULT 0,
    tts_characters      INT DEFAULT 0,
    tts_cost            DECIMAL(10,2) DEFAULT 0,
    llm_tokens          INT DEFAULT 0,
    llm_cost            DECIMAL(10,2) DEFAULT 0,
    email_count         INT DEFAULT 0,
    email_cost          DECIMAL(10,2) DEFAULT 0,

    -- Totals
    total_cost          DECIMAL(10,2) DEFAULT 0,
    total_bookings      INT DEFAULT 0,
    total_calls         INT DEFAULT 0,

    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE(agency_id, period_start)
);

-- ────────────────────────────────────────────────────────────
-- AUTO-UPDATE updated_at TRIGGER
-- ────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER agencies_updated_at
    BEFORE UPDATE ON public.agencies
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER appointments_updated_at
    BEFORE UPDATE ON public.appointments
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();
