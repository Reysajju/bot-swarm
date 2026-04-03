# System Architecture

## High-Level Flow

```
                    ┌─────────────┐
                    │  Customer   │
                    │  Phone Call │
                    └──────┬──────┘
                           │
                    ┌──────▼──────┐
                    │   Vapi AI   │
                    │  Voice Bot  │
                    │ (GPT-4o-mini│
                    │+ ElevenLabs)│
                    └──────┬──────┘
                           │ Tool Calls (HTTPS + HMAC)
                    ┌──────▼──────┐
                    │  n8n Server │
                    │  (Docker)   │
                    │             │
                    │ ┌─────────┐ │
                    │ │ Webhook │ │ ← HMAC Verification
                    │ │ Router  │ │ ← Agency Lookup
                    │ └────┬────┘ │ ← Vertical Routing
                    │      │      │
                    │ ┌────▼────┐ │
                    │ │  Sub-   │ │
                    │ │Workflows│ │ ← Availability / Booking / Cancel
                    │ └────┬────┘ │
                    └──────┼──────┘
                           │
              ┌────────────┼────────────┐
              │            │            │
       ┌──────▼──────┐ ┌──▼───┐ ┌──────▼──────┐
       │  Supabase   │ │Google│ │  Email /    │
       │  (Postgres  │ │Cal   │ │  Webhook    │
       │  + RLS)     │ │ API  │ │  Relay      │
       └─────────────┘ └──────┘ └─────────────┘

       ┌──────────────────────────────────────┐
       │          Agency Portal               │
       │  (Landing + Onboarding + Dashboard)  │
       └──────────────────────────────────────┘
```

## Security Layers

1. **Network**: Caddy reverse proxy (auto-SSL, never expose n8n port)
2. **Authentication**: HMAC-SHA256 webhook signatures with replay protection
3. **Authorization**: Supabase Row Level Security (tenant isolation)
4. **Encryption**: AES-256-GCM for OAuth tokens at rest
5. **API Keys**: bcrypt-hashed, prefix-indexed for agency cloud API access

## Data Flow: Booking a Call

```
1. Customer calls Vapi phone number
2. Vapi identifies agency via assistant metadata (agency_id)
3. Customer says "I'd like to book next Tuesday"
4. Vapi LLM converts to ISO date, calls check_availability tool
5. n8n receives tool call → verifies HMAC → looks up agency
6. n8n decrypts Google Calendar token → queries FreeBusy API
7. n8n generates available slots → responds to Vapi
8. Vapi speaks slots to customer → customer picks a time
9. Vapi calls book_appointment tool with all details
10. n8n re-validates slot (race condition protection)
11. n8n creates Google Calendar event
12. n8n calls book_appointment_atomic() — DB EXCLUDE constraint prevents double-booking
13. n8n triggers notification workflow:
    - Platform email → Resend API
    - Custom SMTP → Agency's mail server
    - Custom webhook → POST to agency's URL (HMAC-signed)
14. n8n logs everything to bookings_log
15. Vapi confirms to customer → call ends
```

## Automated Background Jobs

| Job | Schedule | Purpose |
|-----|----------|---------|
| Token Refresh | Every 30 min | Refresh expiring Google OAuth tokens |
| Token Health Check | Daily 6 AM | Alert on tokens failing to refresh |
| Daily Reminders | Daily 6 PM | Email reminder for tomorrow's appointments |
| Metrics Rollup | Weekly | Calculate per-agency costs and usage |
| Error Handler | On-failure | Classify and alert on workflow errors |
