import csv
import random
from datetime import datetime, timedelta

random.seed(42)

PLANS = ["Starter", "Growth", "Scale"]
CHANNELS = ["Organic", "Paid Search", "Referral", "Direct"]
EVENT_TYPES = ["signup", "onboarding_complete", "first_key_action", "feature_used", "churn"]

N_TENANTS = 500
START = datetime(2025, 9, 1)
DAYS = 270  # ~9 months of activity, through Jun 2026

rows = []
tenant_id = 1
event_id = 1

for t in range(N_TENANTS):
    tenant_id_str = f"T{tenant_id:04d}"
    signup_offset = random.randint(0, DAYS - 60)
    signup_date = START + timedelta(days=signup_offset)
    plan = random.choices(PLANS, weights=[0.5, 0.35, 0.15])[0]
    channel = random.choices(CHANNELS, weights=[0.38, 0.29, 0.18, 0.15])[0]
    mrr = {"Starter": 49, "Growth": 199, "Scale": 599}[plan]

    rows.append([event_id, tenant_id_str, "signup", signup_date.date().isoformat(), plan, channel, mrr])
    event_id += 1

    # onboarding completion (78% complete within 3 days)
    if random.random() < 0.78:
        onb_date = signup_date + timedelta(days=random.randint(0, 3))
        rows.append([event_id, tenant_id_str, "onboarding_complete", onb_date.date().isoformat(), plan, channel, mrr])
        event_id += 1

        # first key action (58% of those who onboarded)
        if random.random() < 0.58:
            fka_date = onb_date + timedelta(days=random.randint(0, 5))
            rows.append([event_id, tenant_id_str, "first_key_action", fka_date.date().isoformat(), plan, channel, mrr])
            event_id += 1

            # ongoing feature usage events (simulate activation -> retention)
            active = True
            last_date = fka_date
            for week in range(1, 30):
                if not active:
                    break
                # probability of staying active decays over time, better for higher plans
                base_p = {"Starter": 0.80, "Growth": 0.87, "Scale": 0.92}[plan]
                if random.random() < base_p:
                    last_date = last_date + timedelta(days=7)
                    if last_date > START + timedelta(days=DAYS):
                        break
                    rows.append([event_id, tenant_id_str, "feature_used", last_date.date().isoformat(), plan, channel, mrr])
                    event_id += 1
                else:
                    active = False
                    churn_date = last_date + timedelta(days=random.randint(1, 7))
                    if churn_date <= START + timedelta(days=DAYS):
                        rows.append([event_id, tenant_id_str, "churn", churn_date.date().isoformat(), plan, channel, 0])
                        event_id += 1

    tenant_id += 1

rows.sort(key=lambda r: r[3])

with open("/home/claude/projects/github-repo/data/saas_events.csv", "w", newline="") as f:
    writer = csv.writer(f)
    writer.writerow(["event_id", "tenant_id", "event_type", "event_date", "plan", "channel", "mrr"])
    writer.writerows(rows)

print(f"Generated {len(rows)} events across {N_TENANTS} tenants")
