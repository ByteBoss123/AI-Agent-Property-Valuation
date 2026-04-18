# Patriot Protocol — Backend Setup
## From zero to running API in ~10 minutes

---

## What this is
Express + TypeScript REST API. Sits between PostgreSQL and the Next.js dashboard.
- `GET  /api/properties`        — all listings + KPIs + review queue
- `GET  /api/properties/search` — search by address/city/zip
- `GET  /api/properties/:id`    — full drill-down (valuations, anomalies, timeline)
- `PATCH /api/properties/:id/anomalies/:anomalyId/resolve` — mark resolved
- `POST /api/chat`              — chatbot (Claude primary, OpenAI fallback)
- `GET  /health`                — server + DB status

---

## Prerequisites
- Node.js 20+ — https://nodejs.org
- PostgreSQL 15 — https://postgresql.org/download
- Python 3.11+ (for load_csv.py) — https://python.org

---

## Step 1 — PostgreSQL setup

```bash
# Create the database
psql -U postgres -c "CREATE DATABASE fannie_mae;"

# Run schema (creates all 7 tables + 4 views)
psql -U postgres -d fannie_mae -f db/migrations/001_schema.sql

# Load seed data (10 Fairfax VA properties, timeline, BPO — works immediately for demo)
psql -U postgres -d fannie_mae -f db/migrations/002_seed.sql

# Verify
psql -U postgres -d fannie_mae -c "SELECT total_listings, needs_review_count FROM dashboard_kpis;"
# Should print: 10 | 3
```

---

## Step 2 — Environment

```bash
cp .env.example .env
```

Edit `.env`:
```
DATABASE_URL=postgresql://postgres:password@localhost:5432/fannie_mae
ANTHROPIC_API_KEY=sk-ant-your-key-here
OPENAI_API_KEY=sk-your-openai-key-here   # optional fallback
PORT=4000
NODE_ENV=development
CORS_ORIGINS=http://localhost:3000
```

Get Anthropic key free at: https://console.anthropic.com  
Only one LLM key needed — Anthropic checked first, OpenAI fallback if not set.

---

## Step 3 — Install and run

```bash
npm install
npm run dev
```

Server starts at http://localhost:4000  
Hot reload enabled — edits to src/ restart automatically.

---

## Step 4 — Test it's working

```bash
# Health check
curl http://localhost:4000/health

# All properties
curl http://localhost:4000/api/properties | python3 -m json.tool | head -50

# Drill into one property (copy an ID from above)
curl http://localhost:4000/api/properties/<id>

# Search
curl "http://localhost:4000/api/properties/search?q=roberts"

# Chatbot
curl -X POST http://localhost:4000/api/chat \
  -H "Content-Type: application/json" \
  -d '{"message": "Tell me about the Roberts Road property", "session_id": "test"}'
```

---

## Step 5 — Load Amara's real data (when ready)

When Amara gives you `final_for_db.csv`:

```bash
pip install pandas psycopg2-binary
python scripts/load_csv.py final_for_db.csv
```

This writes into all 5 tables: properties, valuations (Zillow/Redfin/Appraisal/BPO/AVM),
anomalies, audit_log, and valuation_history (for the timeline chart).

---

## Step 6 — Connect the Next.js dashboard

In your Next.js `.env.local`, point to this backend:
```
NEXT_PUBLIC_API_URL=http://localhost:4000
```

Then in your dashboard components, fetch from:
```js
fetch(`${process.env.NEXT_PUBLIC_API_URL}/api/properties`)
fetch(`${process.env.NEXT_PUBLIC_API_URL}/api/chat`, { method: 'POST', ... })
```

---

## Production build

```bash
npm run build      # compiles TypeScript to dist/
npm start          # runs compiled output
```

---

## API Reference

### GET /api/properties
Returns `{ listings[], kpis, queue[], count }`.  
Query params: `limit` (default 500), `offset` (default 0).

### GET /api/properties/search?q=roberts
Returns `{ results[], count }`.

### GET /api/properties/:id
Returns `{ property, valuations[], anomalies[], images[], comps[], auditLog[], timeline[] }`.

### PATCH /api/properties/:id/anomalies/:anomalyId/resolve
Body: `{ userId, notes }` (notes required).  
Returns `{ success, anomalyId, resolvedBy }`.

### POST /api/chat
Body: `{ message, session_id?, user_id? }`.  
Returns `{ reply, sources[], duration_ms }`.  
Session history maintained 30 min then auto-cleared.

### GET /health
Returns `{ status, db, timestamp, uptime_s, listings, needs_review }`.
