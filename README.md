# Patriot Protocol
### Agentic AI Property Valuation Assistant
**George Mason University — CEC TechConnect DC**
**Fannie Mae Sustainable Communities Innovation Challenge**
**Deadline: April 18, 2026**

---

## Team

| Name | Role | Package |
|------|------|---------|
| Amara | AI/ML + Ingestion | `pipeline/` |
| Quoc  | DB write + pipeline runner | `pipeline/` + `backend/scripts/` |
| Ibraheem | Database + Backend API | `backend/` |
| Shoe | Dashboard + Frontend | `dashboard/` |

---

## What this does

Pulls property data from **7 public sources** (Zillow, Redfin, FHFA, HUD, Fairfax County, CoreLogic, OpenData), parses XML/PDF valuation documents, scores property condition using computer vision (ResNet-50), runs a Random Forest AVM to produce value estimates with floor/ceiling ranges, flags anomalies when sources diverge, and surfaces everything through a chatbot and dashboard.

---

## Project structure

```
patriot_protocol/
│
├── pipeline/                  ← Amara & Quoc — Python data pipeline
│   ├── main.py                  Entry point: scrape→merge→ML→CV→DB
│   ├── scraper/scraper.py       7-source async scraper
│   ├── parser/parser.py         XML, PDF, raw text parser
│   ├── ml/merger.py             Dedup + cross-validate + anomaly flags
│   ├── ml/model.py              Random Forest AVM (floor/ceiling)
│   ├── vision/cv_pipeline.py    ResNet-50 condition scorer + CLIP
│   ├── db/writer.py             Writes to PostgreSQL (Quoc)
│   ├── utils/helpers.py         Shared helpers: sf(), si(), normalize_address()
│   └── requirements.txt
│
├── backend/                   ← Ibraheem — Express REST API
│   ├── src/server.ts            Entry point, all middleware
│   ├── src/lib/db.ts            PostgreSQL pool + all queries
│   ├── src/lib/chatbot.ts       Claude + OpenAI, session mgmt
│   ├── src/routes/properties.ts GET/PATCH property routes
│   ├── src/routes/chat.ts       POST /api/chat
│   ├── src/routes/health.ts     GET /health
│   ├── src/middleware/          Error handling + asyncHandler
│   ├── db/migrations/
│   │   ├── 001_schema.sql       7 tables + 4 views
│   │   └── 002_seed.sql         10 Fairfax VA properties (demo data)
│   └── scripts/load_csv.py      Loads Amara's CSV into PostgreSQL
│
└── dashboard/                 ← Shoe — Next.js frontend
    ├── src/lib/db.ts            Direct PostgreSQL queries (SSR)
    ├── src/pages/api/
    │   ├── properties.ts        API route: listings + KPIs
    │   ├── property/[id].ts     API route: drill-down
    │   └── chat.ts              API route: chatbot
    └── package.json + tsconfig.json
```

---

## How the three parts connect

```
Amara runs pipeline/main.py
        ↓
Saves final_for_db.csv
        ↓
Quoc runs: python backend/scripts/load_csv.py final_for_db.csv
        ↓
PostgreSQL gets populated (7 tables)
        ↓
backend/ Express API reads from PostgreSQL → localhost:4000
        ↓
dashboard/ Next.js fetches from API → localhost:3000
        ↓
User sees listings, anomalies, timeline chart, chatbot
```

---

## Quick start — all three parts

### 1. PostgreSQL
```bash
psql -U postgres -c "CREATE DATABASE fannie_mae;"
psql -U postgres -d fannie_mae -f backend/db/migrations/001_schema.sql
psql -U postgres -d fannie_mae -f backend/db/migrations/002_seed.sql
# Verify: should print total_listings=10, needs_review_count=3
psql -U postgres -d fannie_mae -c "SELECT total_listings, needs_review_count FROM dashboard_kpis;"
```

### 2. Backend API
```bash
cd backend
cp .env.example .env
# Edit .env: fill in DATABASE_URL and ANTHROPIC_API_KEY
npm install
npm run dev
# → http://localhost:4000
```

### 3. Dashboard
```bash
cd dashboard
# Create .env.local:
echo "DATABASE_URL=postgresql://postgres:password@localhost:5432/fannie_mae" > .env.local
echo "ANTHROPIC_API_KEY=sk-ant-your-key" >> .env.local
npm install
npm run dev
# → http://localhost:3000
```

### 4. Pipeline (Colab or local)
```bash
cd pipeline
pip install -r requirements.txt
python main.py --no-db      # test without writing to DB
python main.py              # full run including DB write
# Saves: final_for_db.csv
```

### 5. Load Amara's output into DB
```bash
python backend/scripts/load_csv.py pipeline/final_for_db.csv
```

---

## Environment variables

### backend/.env
```
DATABASE_URL=postgresql://postgres:password@localhost:5432/fannie_mae
ANTHROPIC_API_KEY=sk-ant-...
OPENAI_API_KEY=sk-...         # optional fallback
PORT=4000
NODE_ENV=development
CORS_ORIGINS=http://localhost:3000
```

### dashboard/.env.local
```
DATABASE_URL=postgresql://postgres:password@localhost:5432/fannie_mae
ANTHROPIC_API_KEY=sk-ant-...
NEXT_PUBLIC_API_URL=http://localhost:4000
```

### pipeline/.env
```
DATABASE_URL=postgresql://postgres:password@localhost:5432/fannie_mae
ZILLOW_API_KEY=           # optional — RapidAPI free tier
HUD_API_KEY=              # optional — free at huduser.gov
CORELOGIC_API_KEY=        # optional — skip for demo
```

> All scrapers have demo fallbacks — nothing crashes without API keys.

---

## Challenge requirements coverage

| Requirement | Slide | File |
|-------------|-------|------|
| Read XML/PDF valuation files | 3 | `pipeline/parser/parser.py` |
| 7 data sources (Zillow, Redfin, FHFA, HUD, County, CoreLogic, OpenData) | 3 | `pipeline/scraper/scraper.py` |
| Computer vision on images | 3 | `pipeline/vision/cv_pipeline.py` |
| Coalesce data across sources | 3 | `pipeline/ml/merger.py` |
| Flag anomalies for analyst review | 4 | `pipeline/ml/merger.py` + `ml/model.py` |
| AVM with floor and ceiling | 4 | `pipeline/ml/model.py` |
| Appraisal + BPO + AVM alignment | 4 | `backend/db/migrations/001_schema.sql` |
| Chatbot drill-down | 4 | `backend/src/lib/chatbot.ts` |
| Audit log all interactions | 4 | `backend/db/migrations/001_schema.sql` |
| Improve response times | 5 | Parallel scraping + pre-computed scores |
| Historical property roadmap | 5 | `valuation_history` table + `property_timeline` view |

---

## Demo script (April 18)

1. Open `http://localhost:3000` — show 10 Fairfax VA listings
2. Click **4210 Roberts Rd** — Zillow $725k vs Appraisal $568k = **27.6% divergence, flagged HIGH**
3. Show the **timeline chart** — 3 scrape runs over 30 days
4. Open the chatbot — ask *"Tell me about Roberts Road"*
5. Show the review queue — 3 properties needing analyst attention
6. Say: *"65% faster valuation. 7 sources unified. 10+ data points cross-validated automatically."*

## Offline evaluation

See [the offline agent and vision evaluation harness](evaluation/README.md) for exact-match, tool-use, paired latency, and leakage-checked CV metrics using authorized prediction exports. No new production performance is claimed.
