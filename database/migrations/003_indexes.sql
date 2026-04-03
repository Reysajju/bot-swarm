-- ============================================================
-- Bot Swarm — Performance Indexes
-- Migration 003: Indexes for RLS policies & frequent queries
-- ============================================================

-- ── Appointments ──

-- Primary tenant lookup (used by EVERY RLS check)
CREATE INDEX idx_appointments_agency_id
    ON public.appointments(agency_id);

-- Availability queries: "what's booked on this date?"
CREATE INDEX idx_appointments_agency_date_status
    ON public.appointments(agency_id, appointment_date, status);

-- Time-range overlap queries (supports EXCLUDE constraint)
CREATE INDEX idx_appointments_time_range
    ON public.appointments(agency_id, appointment_time, appointment_end_time)
    WHERE status = 'confirmed';

-- Customer lookup
CREATE INDEX idx_appointments_customer_phone
    ON public.appointments(agency_id, customer_phone);

CREATE INDEX idx_appointments_customer_email
    ON public.appointments(agency_id, customer_email)
    WHERE customer_email IS NOT NULL;

-- Status filter + date for dashboard views
CREATE INDEX idx_appointments_status_date
    ON public.appointments(agency_id, status, appointment_date DESC);

-- Google Calendar sync (find appointments needing sync)
CREATE INDEX idx_appointments_gcal_sync
    ON public.appointments(agency_id)
    WHERE gcal_event_id IS NULL AND status = 'confirmed';

-- ── Bookings Log ──

-- Per-agency audit trail (newest first)
CREATE INDEX idx_bookings_log_agency_time
    ON public.bookings_log(agency_id, created_at DESC);

-- Error monitoring dashboard
CREATE INDEX idx_bookings_log_errors
    ON public.bookings_log(status, created_at DESC)
    WHERE status = 'error';

-- Action-specific queries (e.g., "all book_failed in last hour")
CREATE INDEX idx_bookings_log_action_time
    ON public.bookings_log(action, created_at DESC);

-- ── Agencies ──

-- Active agencies filter
CREATE INDEX idx_agencies_active
    ON public.agencies(is_active)
    WHERE is_active = true;

-- Token refresh scheduling: find tokens expiring soon
CREATE INDEX idx_agencies_token_expiry
    ON public.agencies(token_expires_at)
    WHERE gcal_token_encrypted IS NOT NULL AND is_active = true;

-- API key prefix lookup (for API authentication)
CREATE INDEX idx_agencies_api_key_prefix
    ON public.agencies(api_key_prefix)
    WHERE api_key_prefix IS NOT NULL;

-- Vertical filtering (for analytics)
CREATE INDEX idx_agencies_vertical
    ON public.agencies(vertical);

-- ── Cost Tracking ──

-- Billing period lookups
CREATE INDEX idx_cost_tracking_agency_period
    ON public.cost_tracking(agency_id, period_start DESC);
