# SaaS KPI Dashboard — North Star & Activation Metrics

A self-contained analytics project simulating a multi-tenant SaaS product's event data, and the SQL layer used to derive its core KPIs: MRR, churn, activation funnel, and cohort retention.

Built as a portfolio project to demonstrate SQL fluency (joins, CTEs, window functions) and product-analytics thinking — defining a North Star metric and an activation funnel, then linking onboarding behavior to 30-day retention.

## Project Structure

```
.
├── data/
│   └── saas_events.csv        # 500 simulated tenants, ~2.5K events, Sep 2025–Jun 2026
├── sql/
│   ├── schema.sql              # table + tenants view (CTE + window function)
│   ├── 01_mrr_and_churn.sql    # MRR, MoM growth, churn rate by plan/month
│   ├── 02_activation_funnel.sql# signup → onboarding → first key action, by channel
│   └── 03_cohort_retention.sql # D1/D7/D14/D30 retention by signup cohort
├── generate_data.py            # script used to simulate the event dataset
└── README.md
```

## North Star Metric

**Weekly Active Tenants completing a "key action"** (the core workflow event that correlates most strongly with 30-day retention in this dataset). Everything downstream — the activation funnel and retention curves — is built to explain movement in this number.

## Activation Funnel

```
Signup → Onboarding Complete → First Key Action → Day-7 Active
```

`02_activation_funnel.sql` breaks this down by acquisition channel, surfacing where onboarding drop-off is highest so the funnel can be prioritized by channel quality, not just in aggregate.

## Dataset

`data/saas_events.csv` is a synthetic event log (seeded for reproducibility) with the following schema:

| Column | Description |
|---|---|
| `event_id` | Unique event identifier |
| `tenant_id` | Workspace/tenant identifier |
| `event_type` | `signup`, `onboarding_complete`, `first_key_action`, `feature_used`, `churn` |
| `event_date` | Date of the event |
| `plan` | `Starter`, `Growth`, `Scale` |
| `channel` | `Organic`, `Paid Search`, `Referral`, `Direct` |
| `mrr` | MRR associated with the tenant's plan at event time |

Regenerate it anytime with:
```bash
python generate_data.py
```

## SQL Highlights

- **`schema.sql`** — derives a `tenants` dimension from raw events using `ROW_NUMBER() OVER (PARTITION BY ...)` to pick each tenant's first signup record.
- **`01_mrr_and_churn.sql`** — uses `LAG() OVER (PARTITION BY plan ORDER BY month)` to compute month-over-month MRR growth, and a `LEFT JOIN` against a churn CTE to compute churn rate per plan per month.
- **`02_activation_funnel.sql`** — joins the `tenants` view against a per-tenant funnel-step CTE to break activation down by channel.
- **`03_cohort_retention.sql`** — classic cohort retention pattern: join events back to each tenant's signup date, compute `days_since_signup`, then flag D1/D7/D14/D30 retention with conditional aggregation.

Written in standard SQL (PostgreSQL / DuckDB compatible). To run against the CSV directly, load it into DuckDB:

```sql
CREATE TABLE events AS SELECT * FROM read_csv_auto('data/saas_events.csv');
```
then run `schema.sql` followed by any query in `sql/`.

## Why this project

Built to pair with a Power BI dashboard covering the same funnel/retention metrics — this repo is the SQL layer underneath it, showing the actual queries used to go from raw events to the numbers on the dashboard.
