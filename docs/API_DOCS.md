# Bot Swarm — API Documentation

## Authentication

All API requests require an API key passed in the `Authorization` header:

```
Authorization: Bearer bswm_your_api_key_here
```

API keys are generated during onboarding and can be rotated from the dashboard.

---

## Endpoints

### Check Availability

```http
POST /webhook/api/check-availability
```

**Request:**
```json
{
    "date": "2026-04-07"
}
```

**Response:**
```json
{
    "available": true,
    "date": "2026-04-07",
    "slots": [
        {
            "start": "2026-04-07T09:00:00Z",
            "end": "2026-04-07T10:00:00Z",
            "time_24h": "09:00",
            "display": "9:00 AM"
        },
        {
            "start": "2026-04-07T10:00:00Z",
            "end": "2026-04-07T11:00:00Z",
            "time_24h": "10:00",
            "display": "10:00 AM"
        }
    ],
    "total_available": 6
}
```

---

### Book Appointment

```http
POST /webhook/api/book-appointment
```

**Request:**
```json
{
    "date": "2026-04-07",
    "time": "10:00",
    "customer_name": "John Doe",
    "customer_phone": "+15551234567",
    "customer_email": "john@example.com",
    "service_type": "cleaning",
    "notes": "First-time patient"
}
```

**Response (success):**
```json
{
    "success": true,
    "appointment_id": "550e8400-e29b-41d4-a716-446655440000",
    "message": "Appointment confirmed for Monday, April 7 at 10:00 AM."
}
```

**Response (slot taken):**
```json
{
    "success": false,
    "error": "slot_taken",
    "message": "That time slot was just booked.",
    "alternatives": ["10:30 AM", "11:00 AM", "2:00 PM"]
}
```

---

### Cancel Appointment

```http
POST /webhook/api/cancel-appointment
```

**Request:**
```json
{
    "customer_name": "John Doe",
    "customer_phone": "+15551234567",
    "date": "2026-04-07",
    "reason": "Schedule conflict"
}
```

**Response:**
```json
{
    "success": true,
    "message": "Your cleaning appointment on Monday, April 7 at 10:00 AM has been cancelled."
}
```

---

## Webhook Events

If your agency uses `custom_webhook` notification mode, we POST events to your registered URL.

### Event Format

```json
{
    "event": "booking_created",
    "timestamp": "2026-04-03T15:30:00Z",
    "agency_id": "acme_dental_001",
    "booking": {
        "customer_name": "John Doe",
        "customer_phone": "+15551234567",
        "customer_email": "john@example.com",
        "date": "Monday, April 7, 2026",
        "time": "10:00 AM",
        "service_type": "cleaning",
        "appointment_id": "550e8400-e29b-41d4-a716-446655440000"
    }
}
```

### Event Types

| Event | Description |
|-------|------------|
| `booking_created` | New appointment booked |
| `booking_cancelled` | Appointment cancelled |
| `reminder` | 24-hour reminder sent |

### Webhook Verification

If you provided a `webhook_secret`, each request includes HMAC-SHA256 signature headers:

```
X-BotSwarm-Signature: hmac_hex_string
X-BotSwarm-Timestamp: unix_timestamp_ms
X-BotSwarm-Event: booking_created
```

Verify by computing:
```
HMAC-SHA256(webhook_secret, "{timestamp}.{json_body}")
```

---

## Rate Limits

| Endpoint | Limit |
|----------|-------|
| Check Availability | 60 req/min |
| Book Appointment | 30 req/min |
| Cancel Appointment | 30 req/min |

## Error Codes

| Code | Description |
|------|------------|
| 401 | Invalid or missing API key |
| 403 | Agency is inactive |
| 404 | Appointment or agency not found |
| 409 | Slot conflict (double-booking prevented) |
| 429 | Rate limit exceeded |
| 500 | Internal server error |
