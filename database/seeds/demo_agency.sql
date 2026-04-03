-- ============================================================
-- Bot Swarm — Demo Agency Seed Data
-- For development and testing
-- ============================================================

-- Insert a demo dental agency
INSERT INTO public.agencies (
    agency_id, business_name, vertical,
    contact_name, contact_email, timezone,
    booking_window_days, slot_duration_minutes,
    operating_hours, max_daily_bookings,
    service_types,
    notification_mode,
    custom_greeting,
    is_active, onboarding_completed
) VALUES (
    'demo_dental_001',
    'Bright Smile Dental',
    'dental',
    'Dr. Sarah Mitchell',
    'sarah@brightsmile.com',
    'America/New_York',
    14, 30,
    '{
        "mon": {"start": "08:00", "end": "17:00"},
        "tue": {"start": "08:00", "end": "17:00"},
        "wed": {"start": "08:00", "end": "17:00"},
        "thu": {"start": "08:00", "end": "17:00"},
        "fri": {"start": "08:00", "end": "14:00"}
    }'::jsonb,
    15,
    '["cleaning", "checkup", "whitening", "emergency"]'::jsonb,
    'platform_email',
    'Hi, thanks for calling Bright Smile Dental! I can help you schedule your next appointment. What day works best for you?',
    true, false
);

-- Insert a demo plumbing agency
INSERT INTO public.agencies (
    agency_id, business_name, vertical,
    contact_name, contact_email, timezone,
    booking_window_days, slot_duration_minutes,
    operating_hours, max_daily_bookings,
    service_types,
    notification_mode,
    custom_webhook_url,
    custom_webhook_secret,
    is_active, onboarding_completed
) VALUES (
    'demo_plumbing_001',
    'FlowFix Plumbing',
    'plumbing',
    'Mike Johnson',
    'mike@flowfix.com',
    'America/Chicago',
    7, 120,
    '{
        "mon": {"start": "07:00", "end": "18:00"},
        "tue": {"start": "07:00", "end": "18:00"},
        "wed": {"start": "07:00", "end": "18:00"},
        "thu": {"start": "07:00", "end": "18:00"},
        "fri": {"start": "07:00", "end": "18:00"},
        "sat": {"start": "08:00", "end": "14:00"}
    }'::jsonb,
    8,
    '["repair", "installation", "inspection", "emergency"]'::jsonb,
    'custom_webhook',
    'https://flowfix.com/api/webhooks/bookings',
    'whsec_demo_secret_for_flowfix',
    true, false
);

-- Insert a demo restaurant agency
INSERT INTO public.agencies (
    agency_id, business_name, vertical,
    contact_name, contact_email, timezone,
    booking_window_days, slot_duration_minutes,
    operating_hours, max_daily_bookings,
    service_types,
    notification_mode,
    custom_email_smtp_host, custom_email_smtp_port,
    custom_email_smtp_user, custom_email_from,
    is_active, onboarding_completed
) VALUES (
    'demo_restaurant_001',
    'Casa Bella',
    'restaurant',
    'Antonio Rossi',
    'antonio@casabella.com',
    'America/Los_Angeles',
    30, 90,
    '{
        "tue": {"start": "17:00", "end": "22:00"},
        "wed": {"start": "17:00", "end": "22:00"},
        "thu": {"start": "17:00", "end": "22:00"},
        "fri": {"start": "17:00", "end": "23:00"},
        "sat": {"start": "17:00", "end": "23:00"},
        "sun": {"start": "16:00", "end": "21:00"}
    }'::jsonb,
    40,
    '["dinner_2", "dinner_4", "dinner_6", "private_dining"]'::jsonb,
    'custom_email',
    'smtp.casabella.com', 587,
    'reservations@casabella.com', 'reservations@casabella.com',
    true, false
);

-- Insert some demo appointments
INSERT INTO public.appointments (
    agency_id, customer_name, customer_phone, customer_email,
    appointment_date, appointment_time, appointment_end_time,
    service_type, status, booked_via
) VALUES
(
    'demo_dental_001', 'John Doe', '+15551234567', 'john@example.com',
    CURRENT_DATE + 1, (CURRENT_DATE + 1)::timestamp + interval '10 hours',
    (CURRENT_DATE + 1)::timestamp + interval '10 hours 30 minutes',
    'cleaning', 'confirmed', 'voice_ai'
),
(
    'demo_dental_001', 'Jane Smith', '+15559876543', 'jane@example.com',
    CURRENT_DATE + 1, (CURRENT_DATE + 1)::timestamp + interval '14 hours',
    (CURRENT_DATE + 1)::timestamp + interval '14 hours 30 minutes',
    'checkup', 'confirmed', 'voice_ai'
),
(
    'demo_plumbing_001', 'Bob Wilson', '+15551112222', 'bob@example.com',
    CURRENT_DATE + 2, (CURRENT_DATE + 2)::timestamp + interval '9 hours',
    (CURRENT_DATE + 2)::timestamp + interval '11 hours',
    'repair', 'confirmed', 'api'
);
