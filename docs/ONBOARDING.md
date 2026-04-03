# Agency Onboarding Runbook

## Prerequisites

Before onboarding a new agency, ensure:
- [ ] Docker stack is running (`docker-compose up -d`)
- [ ] n8n workflows are imported and active
- [ ] Supabase migrations have been applied
- [ ] Google OAuth app is verified (production)
- [ ] Resend API key is configured (for platform email)

---

## Self-Service Onboarding (Preferred)

1. Agency visits `https://yourdomain.com/onboarding.html`
2. Fills out the 5-step form:
   - Business details (name, vertical, contact, timezone)
   - Scheduling config (duration, hours, services)
   - Calendar connection (Google OAuth)
   - Notification preference (platform email / custom SMTP / webhook)
   - Bot config (greeting, instructions, email template)
3. Form submits → Agency record created in Supabase
4. n8n onboarding webhook triggers:
   - Creates Vapi assistant via API
   - Assigns phone number
   - Generates API key
   - Sends welcome email
5. Agency receives confirmation with:
   - Agency ID
   - Bot phone number
   - API key (shown once)
   - Dashboard link

---

## Manual Onboarding (Admin)

If the agency can't self-service:

### Step 1: Create Agency Record

```sql
INSERT INTO public.agencies (
    agency_id, business_name, vertical,
    contact_name, contact_email, timezone,
    booking_window_days, slot_duration_minutes,
    operating_hours, notification_mode,
    is_active
) VALUES (
    'agency_name_001',         -- unique ID
    'Agency Business Name',
    'dental',                  -- vertical
    'Contact Person',
    'contact@agency.com',
    'America/New_York',
    14, 60,                    -- 14 days window, 60 min slots
    '{"mon":{"start":"09:00","end":"17:00"},...}',
    'platform_email',
    true
);
```

### Step 2: Generate API Key

```sql
SELECT generate_api_key('agency_name_001');
-- Returns: { "key": "bswm_...", "prefix": "bswm_abc12345" }
-- SAVE THE FULL KEY — it's only shown once!
```

### Step 3: Connect Google Calendar

1. Call OAuth initiate endpoint:
   ```
   POST /webhook/oauth/initiate
   { "agency_id": "agency_name_001", "calendar_id": "primary" }
   ```
2. Send the returned OAuth URL to the agency contact
3. They authorize → callback stores encrypted tokens automatically

### Step 4: Create Vapi Assistant

Use the Vapi API to create an assistant using the template from
`vapi/assistants/base_booking_assistant.json`, replacing template variables
with agency-specific values.

### Step 5: Test

1. Call the assigned Vapi phone number
2. Ask for availability on a future date
3. Book a test appointment
4. Verify:
   - Google Calendar event created
   - Email confirmation sent (or webhook received)
   - Appointment appears in Supabase
   - bookings_log has entries

### Step 6: Go Live

```sql
UPDATE agencies SET onboarding_completed = true WHERE agency_id = 'agency_name_001';
```

---

## Troubleshooting

| Issue | Fix |
|-------|-----|
| "Calendar not connected" | Re-run OAuth flow, check token in DB |
| Booking fails silently | Check n8n execution logs for errors |
| Email not sent | Verify Resend API key / SMTP credentials |
| Webhook not received | Check agency's webhook URL is accessible |
| Token refresh failing | Check Google OAuth app status, re-authorize |
| Double booking | Verify btree_gist extension is installed |
