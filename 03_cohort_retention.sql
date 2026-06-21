-- 03_cohort_retention.sql
-- D1 / D7 / D14 / D30 retention by signup-month cohort.
-- Demonstrates: window functions, date math, CTEs.

WITH cohort_base AS (
    SELECT
        tenant_id,
        DATE_TRUNC('month', signup_date) AS cohort_month,
        signup_date
    FROM tenants
),
activity AS (
    SELECT
        e.tenant_id,
        e.event_date,
        c.cohort_month,
        c.signup_date,
        (e.event_date - c.signup_date) AS days_since_signup
    FROM events e
    JOIN cohort_base c
        ON e.tenant_id = c.tenant_id
    WHERE e.event_type IN ('feature_used', 'first_key_action')
),
retention_flags AS (
    SELECT
        tenant_id,
        cohort_month,
        MAX(CASE WHEN days_since_signup BETWEEN 0 AND 1 THEN 1 ELSE 0 END) AS retained_d1,
        MAX(CASE WHEN days_since_signup BETWEEN 0 AND 7 THEN 1 ELSE 0 END) AS retained_d7,
        MAX(CASE WHEN days_since_signup BETWEEN 0 AND 14 THEN 1 ELSE 0 END) AS retained_d14,
        MAX(CASE WHEN days_since_signup BETWEEN 0 AND 30 THEN 1 ELSE 0 END) AS retained_d30
    FROM activity
    GROUP BY tenant_id, cohort_month
)
SELECT
    cohort_month,
    COUNT(DISTINCT tenant_id) AS cohort_size,
    ROUND(100.0 * SUM(retained_d1) / COUNT(DISTINCT tenant_id), 1) AS d1_retention_pct,
    ROUND(100.0 * SUM(retained_d7) / COUNT(DISTINCT tenant_id), 1) AS d7_retention_pct,
    ROUND(100.0 * SUM(retained_d14) / COUNT(DISTINCT tenant_id), 1) AS d14_retention_pct,
    ROUND(100.0 * SUM(retained_d30) / COUNT(DISTINCT tenant_id), 1) AS d30_retention_pct
FROM retention_flags
GROUP BY cohort_month
ORDER BY cohort_month;
