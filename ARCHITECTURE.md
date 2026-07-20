# Product Intelligence Platform (PIP) — Architecture Overview

This document summarizes the initial architecture and core components for the Product Intelligence Platform (PIP).

System flow (high level)

User -> Research Request -> Research Job -> Connector Manager -> Data Acquisition Layer -> Validation -> Normalization -> AI Verification -> Product DB -> Analytics -> Reports

Core components to scaffold in this repository:

- Connector Manager: orchestrates connectors, credentials, schedules, retries, health and trust scoring.
- Connectors: pluggable behaviours for API, XML/JSON/CSV/Excel feeds, RSS, approved crawlers, partner integrations, and manual uploads.
- API Management: track providers, rate limits, costs, keys.
- Validation Engine: rule-based checks (required fields, price, barcode, image, duplicates).
- Normalization Engine: convert to canonical product schema.
- AI Verification: cross-source verification, confidence scoring, price/demand estimates.
- Product Database: Postgres with Ecto schemas, partitions, audit/history tables.
- Background Processing: Oban for distributed, priority queues, retries, scheduled jobs.
- LiveView Dashboards: real-time connector & job status, validation/AI progress, reports.
- Logging & Audit: request/response logs, AI decision traceability, audit trails.

This repository will be scaffolded incrementally. First changes add core Ecto schemas and an initial DB migration for connectors, API providers, products, product_sources, validation_results and jobs.

Next steps

- Implement `Connector` behaviour and `ConnectorManager` process.
- Add Oban configuration and worker skeletons for acquisition and validation.
- Implement API provider & credentials management with encryption hooks.
- Build LiveView UI for connectors and job monitoring.
