# Product Intelligence Platform (PIP)

AI-powered product research for the **Pakistani FMCG and organic food market**.

Enter a product name → the system automatically searches e-commerce platforms, the web, trends, suppliers, and demand signals → generates a full intelligence report with scores and launch recommendation.

## Quick Start

```bash
mix setup
mix ecto.migrate
mix run priv/repo/seeds.exs

# Required for AI synthesis
export OPENAI_API_KEY=sk-...

# Optional — better Google/e-commerce search results
export SERPER_API_KEY=...

mix phx.server
```

Visit **http://localhost:4000/analyze**

## Login (default seeds)

| Field | Value |
|-------|-------|
| Email | `admin@pip.local` |
| Password | `Admin@pip123456` |

## How Automation Works

1. User enters **product name only** (e.g. `Pumpkin Seeds`)
2. **15 Oban workers** run in parallel:
   - **Real HTTP search** — DuckDuckGo (free) + Serper API (optional)
   - **E-commerce** — Daraz scrape + site-specific Google searches (Metro, Naheed, Carrefour…)
   - **Trends & demand** — web search for search volume, purchase frequency, need type
   - **AI synthesis** — GPT-4o interprets real evidence into structured JSON
3. Final report with prices, demand, SWOT, scores, and recommendation
4. **Add to Catalog** → auto-fills profile + decision score

## Environment Variables

| Variable | Required | Purpose |
|----------|----------|---------|
| `OPENAI_API_KEY` | Yes | AI analysis synthesis |
| `SERPER_API_KEY` | No | Google Search + Shopping (Pakistan) |
| `DATABASE_URL` | Prod | PostgreSQL |
| `SECRET_KEY_BASE` | Prod | Session encryption |

## Architecture

- Phoenix LiveView + Oban + PostgreSQL
- `Pip.MarketResearch` — automated web/e-commerce fetching
- `Pip.Analysis` — 15-worker intelligence pipeline
- `Pip.DecisionEngine` — scoring from AI reports
- ERPNext sync for approved products only
