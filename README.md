# Liberelo

**AI Voice Booking Bots as a Service** — Enterprise B2B platform where agencies hire freelance AI bots that handle appointment booking, integrated into their existing workflow.

## Architecture

```
Customer Call → Vapi Voice AI → n8n Webhook Router → Google Calendar + Supabase
                                       ↓
                              Email / Custom Webhook / SMTP
                                       ↓
                              Agency Dashboard + API
```

## Tech Stack

| Component | Technology |
|-----------|-----------|
| Voice AI | Vapi + GPT-4o-mini + ElevenLabs Flash |
| Workflow Automation | n8n (self-hosted, Docker) |
| Database | Supabase (PostgreSQL + Row Level Security) |
| Calendar | Google Calendar API (OAuth2) |
| Email | Resend (platform) / Custom SMTP / Webhook relay |
| Reverse Proxy | Caddy (auto-SSL) |
| Encryption | AES-256-GCM for tokens, HMAC-SHA256 for webhooks |

## Quick Start

```bash
# 1. Clone and configure
cp .env.example .env
node scripts/encrypt_token.js  # Generate security keys
# Edit .env with your actual credentials

# 2. Start infrastructure
docker-compose up -d

# 3. Run database migrations (in Supabase SQL Editor)
# Execute files in database/migrations/ in order: 001, 002, 003, 004

# 4. Import n8n workflows
# Upload JSON files from n8n-workflows/ via n8n UI

# 5. Open the webapp
# Serve webapp/ directory or open index.html locally
```

## Directory Structure

```
bot-swarm/
├── docker-compose.yml          # n8n + PostgreSQL + Caddy
├── infrastructure/             # Caddyfile, backup scripts
├── database/migrations/        # SQL schema + RLS + indexes
├── n8n-workflows/              # 12 workflow JSON files
├── vapi/                       # Assistant configs + prompts + tools
├── webapp/                     # Agency portal (onboarding + dashboard)
├── scripts/                    # Encryption, key generation, load tests
└── docs/                       # Architecture, API, onboarding runbook
```

## Security

- **HMAC webhook verification** with replay protection (5-min window)
- **AES-256-GCM** encryption for all stored OAuth tokens
- **Row Level Security** on every Supabase table
- **Caddy reverse proxy** with auto-SSL (never expose n8n directly)
- **API keys** with bcrypt hashing (only prefix stored, not key)

## License

Proprietary — All rights reserved.
