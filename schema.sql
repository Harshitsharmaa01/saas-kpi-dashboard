-- schema.sql
-- Creates the events table and a tenants dimension table used by the KPI queries.
-- Compatible with PostgreSQL / DuckDB syntax.

CREATE TABLE IF NOT EXISTS events (
    event_id     INTEGER PRIMARY KEY,
    tenant_id    VARCHAR(10) NOT NULL,
    event_type   VARCHAR(30) NOT NULL,   -- signup, onboarding_complete, first_key_action, feature_used, churn
    event_date   DATE NOT NULL,
    plan         VARCHAR(20) NOT NULL,   -- Starter, Growth, Scale
    channel      VARCHAR(20) NOT NULL,   -- Organic, Paid Search, Referral, Direct
    mrr          NUMERIC(10,2) NOT NULL  -- monthly recurring revenue tied to the tenant's plan at event time
);

-- Tenants dimension, derived from the first signup event per tenant.
-- In a real warehouse this would be its own source table; here we materialize it
-- from events for convenience using a CTE-based view.

CREATE OR REPLACE VIEW tenants AS
WITH first_signup AS (
    SELECT
        tenant_id,
        plan,
        channel,
        event_date AS signup_date,
        ROW_NUMBER() OVER (PARTITION BY tenant_id ORDER BY event_date ASC) AS rn
    FROM events
    WHERE event_type = 'signup'
)
SELECT tenant_id, plan, channel, signup_date
FROM first_signup
WHERE rn = 1;
