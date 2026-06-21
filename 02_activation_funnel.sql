-- 02_activation_funnel.sql
-- Onboarding -> first key action funnel, joined to tenant acquisition channel.
-- Demonstrates: CTEs, JOINs, conditional aggregation.

WITH funnel_steps AS (
    SELECT
        tenant_id,
        MAX(CASE WHEN event_type = 'signup' THEN 1 ELSE 0 END) AS did_signup,
        MAX(CASE WHEN event_type = 'onboarding_complete' THEN 1 ELSE 0 END) AS did_onboard,
        MAX(CASE WHEN event_type = 'first_key_action' THEN 1 ELSE 0 END) AS did_first_action
    FROM events
    GROUP BY tenant_id
)
SELECT
    t.channel,
    COUNT(*) AS signups,
    SUM(f.did_onboard) AS onboarded,
    SUM(f.did_first_action) AS activated,
    ROUND(100.0 * SUM(f.did_onboard) / COUNT(*), 1) AS onboard_rate_pct,
    ROUND(100.0 * SUM(f.did_first_action) / NULLIF(SUM(f.did_onboard), 0), 1) AS activation_rate_pct
FROM tenants t
JOIN funnel_steps f
    ON t.tenant_id = f.tenant_id
GROUP BY t.channel
ORDER BY signups DESC;
