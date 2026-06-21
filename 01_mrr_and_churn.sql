-- 01_mrr_and_churn.sql
-- Monthly Recurring Revenue and churn rate by month and plan.
-- Demonstrates: CTEs, window functions (LAG, SUM OVER), JOINs.

WITH monthly_mrr AS (
    -- Latest known MRR state per tenant per calendar month
    SELECT
        tenant_id,
        plan,
        DATE_TRUNC('month', event_date) AS month,
        mrr,
        ROW_NUMBER() OVER (
            PARTITION BY tenant_id, DATE_TRUNC('month', event_date)
            ORDER BY event_date DESC
        ) AS rn
    FROM events
    WHERE event_type IN ('signup', 'feature_used', 'churn')
),
mrr_by_month AS (
    SELECT
        month,
        plan,
        SUM(CASE WHEN mrr > 0 THEN mrr ELSE 0 END) AS total_mrr,
        COUNT(DISTINCT tenant_id) FILTER (WHERE mrr > 0) AS active_tenants
    FROM monthly_mrr
    WHERE rn = 1
    GROUP BY month, plan
),
mrr_with_growth AS (
    SELECT
        month,
        plan,
        total_mrr,
        active_tenants,
        LAG(total_mrr) OVER (PARTITION BY plan ORDER BY month) AS prev_month_mrr,
        ROUND(
            100.0 * (total_mrr - LAG(total_mrr) OVER (PARTITION BY plan ORDER BY month))
            / NULLIF(LAG(total_mrr) OVER (PARTITION BY plan ORDER BY month), 0)
        , 1) AS mrr_growth_pct
    FROM mrr_by_month
),
churned_tenants AS (
    SELECT
        DATE_TRUNC('month', event_date) AS month,
        plan,
        COUNT(DISTINCT tenant_id) AS churned_count
    FROM events
    WHERE event_type = 'churn'
    GROUP BY month, plan
)
SELECT
    m.month,
    m.plan,
    m.active_tenants,
    m.total_mrr,
    m.mrr_growth_pct,
    COALESCE(c.churned_count, 0) AS churned_tenants,
    ROUND(100.0 * COALESCE(c.churned_count, 0) / NULLIF(m.active_tenants, 0), 1) AS churn_rate_pct
FROM mrr_with_growth m
LEFT JOIN churned_tenants c
    ON m.month = c.month
    AND m.plan = c.plan
ORDER BY m.month, m.plan;
