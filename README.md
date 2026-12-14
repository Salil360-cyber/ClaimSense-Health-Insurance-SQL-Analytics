# ClaimSense: Health Insurance Claims Analytics (PostgreSQL)

**A PostgreSQL project on a health insurer's data: BFSI (premiums, loss ratio, renewals, fraud flags) and healthcare (hospitals, diagnoses, length of stay, settlement time).** 8 linked tables, about 5.2 lakh rows, a messy monthly feed to clean, and business questions answered with SQL.

> **All data is synthetic** (generated for practice). Members, hospitals and amounts are fictional.

![Claims by month](images/01_monthly_claims.png)

> **How this was built:** with AI assistance. AI tools (such as Claude, ChatGPT or Gemini) helped with the code, formulas, data and documentation. Author: Salil Gokhale.

## Key findings

| # | Question | Finding |
| --- | --- | --- |
| 1 | Which plans lose money? | **Silver loss ratio 102.8%**: it pays out more than it collects. Gold 78.2%, Platinum 53.8% |
| 2 | Who stops renewing? | **Online customers renew at 57.9%** vs 73.7% via agents and 70.3% via banks |
| 3 | Is late payment an early warning? | Policies paid 30+ days late at least once renew at 65.3% vs 70.2% |
| 4 | Which hospitals need a look? | **2 hospitals bill 2.3–2.8× their city average** and admit over 60% of patients on weekends (29.0% overall) |
| 5 | Are waiting-period rules applied? | 348 non-infectious claims worth ₹5.70 crore were paid within 30 days of policy start |
| 6 | How fast are claims settled? | Only **33.1% of cashless decisions within 3 hours**; reimbursement averages 16.5 days, 89.9% within 30 days |
| 7 | What slows settlement? | A document query adds about **10 days** (23.1 vs 13.2 days); 1 in 3 reimbursement claims gets one |
| 8 | Where is the cost? | Orthopaedic + cardiac = 20% of claims but 47.7% of money approved; top 25% of claimants = 67.0% of amount claimed |

| | |
| --- | --- |
| ![Loss ratio by plan](images/02_loss_ratio_by_plan.png) | ![Renewal by channel](images/03_renewal_by_channel.png) |
| ![Hospital outliers](images/04_hospital_outliers.png) | ![Stage time](images/05_stage_time.png) |

## Recommendations

1. **Re-price or re-design the Silver plan** (102.8% loss ratio).
2. **Retention push for online customers** before renewal, plus auto-debit for anyone who paid an instalment 30+ days late.
3. **Field audit** of Lifeline Nursing Home (Gondia) and Shree Sai Care Hospital (Nashik). These are red flags, not proof of fraud.
4. **Fix the waiting-period check** in the claims system and review the 348 early paid claims.
5. **Document checklist at claim submission** to cut queries, the slowest stage (9.5 days on average).

## Data model

```mermaid
erDiagram
    members ||--o{ policies : holds
    policies ||--o{ premium_payments : "paid in"
    policies ||--o{ claims : covers
    members ||--o{ claims : files
    hospitals ||--o{ claims : treats
    diagnoses ||--o{ claims : "diagnosed as"
    claims ||--o{ claim_status_log : "moves through"
```

| Table | Rows | One row is |
| --- | --- | --- |
| members | 60,000 | A customer: age, city, tier, sales channel |
| policies | 86,875 | One policy year: plan, sum insured, premium, status |
| premium_payments | 2,94,130 | A quarterly premium instalment: due and paid dates |
| hospitals | 280 | Hospital: city, network or not, beds |
| diagnoses | 25 | Illness code, category, expected days in hospital |
| claims | 14,514 + 778 | A hospital claim, Jan 2024 – Dec 2025 |
| claim_status_log | 61,914 | Every status change of every claim |
| claims_raw_dec2025 | 823 | December feed as received: text dates, "₹1,24,400" amounts, 45 duplicates |

## What the SQL covers

| File | Business question | SQL used |
| --- | --- | --- |
| [01_schema.sql](sql/01_schema.sql) | Database design | PRIMARY KEY, FOREIGN KEY, NOT NULL, data types |
| [02_data_quality.sql](sql/02_data_quality.sql) | Can we trust the data? | COUNT DISTINCT, LEFT JOIN … IS NULL, COUNT(*) FILTER |
| [03_clean_december_feed.sql](sql/03_clean_december_feed.sql) | Load a messy monthly feed | TRIM, UPPER, INITCAP, regex `~`, TO_DATE, REGEXP_REPLACE, NULLIF, ROW_NUMBER dedupe, INSERT … SELECT |
| [04_claim_kpis.sql](sql/04_claim_kpis.sql) | Claims, approval, rejection reasons | GROUP BY, JOIN, `SUM(COUNT(*)) OVER ()`, DATE_TRUNC |
| [05_bfsi_loss_ratio_renewals.sql](sql/05_bfsi_loss_ratio_renewals.sql) | Loss ratio, collections, renewals | CTEs, CASE buckets, BOOL_OR, FILTER |
| [06_healthcare.sql](sql/06_healthcare.sql) | Length of stay, cost spread, top hospitals | PERCENTILE_CONT, DENSE_RANK … PARTITION BY |
| [07_window_functions.sql](sql/07_window_functions.sql) | Trends and concentration | Running SUM, LAG, ROW_NUMBER, NTILE |
| [08_risk_red_flags.sql](sql/08_risk_red_flags.sql) | Suspicious claims and hospitals | LAG(x, 2), window AVG by city, EXTRACT(DOW), HAVING |
| [09_claim_tat.sql](sql/09_claim_tat.sql) | Settlement speed and bottleneck | Timestamp maths, INTERVAL, LEAD over an event log |
| [10_views_indexes_function.sql](sql/10_views_indexes_function.sql) | Reuse and speed | CREATE VIEW, CREATE INDEX, EXPLAIN ANALYZE, CREATE FUNCTION |

All query outputs are in [sql/RESULTS.md](sql/RESULTS.md).

## Data cleaning example

The December feed arrives as text: three date formats, amounts like "₹1,24,400", 16 spellings of 4 statuses and 45 duplicate rows. Cleaning in SQL:

```sql
CASE WHEN admission_date ~ '^\d{2}-\d{2}-\d{4}$' THEN TO_DATE(admission_date, 'DD-MM-YYYY')
     WHEN admission_date ~ '^\d{4}/\d{2}/\d{2}$' THEN TO_DATE(admission_date, 'YYYY/MM/DD')
     ELSE admission_date::DATE END                                   AS admission_date,
REGEXP_REPLACE(claimed_amount, '[^0-9]', '', 'g')::INTEGER           AS claimed_amount,
UPPER(LEFT(TRIM(claim_status), 1)) || LOWER(SUBSTRING(TRIM(claim_status) FROM 2)) AS claim_status,
ROW_NUMBER() OVER (PARTITION BY TRIM(claim_id) ORDER BY submitted_at) AS rn   -- keep rn = 1
```

Result: 823 raw rows → 778 claims loaded; the 778 orphan rows in the status log drop to 0.

## Window function example: red-flag hospitals

```sql
WITH h AS (
  SELECT hs.hospital_name, hs.city, COUNT(*) AS claims, AVG(c.claimed_amount) AS avg_claim
  FROM claims c JOIN hospitals hs ON hs.hospital_id = c.hospital_id
  GROUP BY hs.hospital_name, hs.city),
x AS (SELECT *, AVG(avg_claim) OVER (PARTITION BY city) AS city_avg FROM h)
SELECT hospital_name, city, claims, ROUND(avg_claim / city_avg, 2) AS ratio
FROM x WHERE claims >= 20 AND avg_claim / city_avg > 2
ORDER BY ratio DESC;
```

| Hospital | Claims | Avg claim | City avg | Ratio |
| --- | --- | --- | --- | --- |
| Lifeline Nursing Home, Gondia | 120 | ₹2,46,882 | ₹89,680 | 2.75 |
| Shree Sai Care Hospital, Nashik | 138 | ₹2,43,185 | ₹1,07,011 | 2.27 |

## How to run

1. Create a database `claimsense` in pgAdmin (PostgreSQL 14+).
2. Run `sql/01_schema.sql`.
3. Import the CSVs from `data/` in this order: hospitals, diagnoses, members, policies, premium_payments, claims, claim_status_log, claims_raw_dec2025 (pgAdmin: right-click table → Import/Export Data → CSV, Header on).
   Or in psql: `\copy hospitals FROM 'data/hospitals.csv' WITH (FORMAT csv, HEADER true)`
4. Run `sql/02` to `sql/10` in order. Run `03` only once: it inserts the December claims.

Tested on PostgreSQL 16.

## Files

```
data/      8 CSV files (synthetic)
sql/       01 schema, 02–10 analysis, RESULTS.md with every output
images/    charts used above
scripts/   generate_data.py: how the synthetic data was made (seeded, reproducible)
```

**Author:** [Salil Gokhale](https://www.linkedin.com/in/salil-gokhale-analytics) · [GitHub](https://github.com/Salil360-cyber)
