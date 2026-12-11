-- ClaimSense | 05_bfsi_loss_ratio_renewals.sql

-- Q5.1 Loss ratio by plan
WITH prem AS (
  SELECT p.plan, SUM(pp.amount_paid) AS premium_collected
  FROM premium_payments pp JOIN policies p ON p.policy_id = pp.policy_id GROUP BY p.plan),
clm AS (
  SELECT p.plan, SUM(c.approved_amount) AS claims_paid
  FROM claims c JOIN policies p ON p.policy_id = c.policy_id GROUP BY p.plan)
SELECT prem.plan, prem.premium_collected, clm.claims_paid,
       ROUND(100.0 * clm.claims_paid / prem.premium_collected, 1) AS loss_ratio_pct
FROM prem JOIN clm ON clm.plan = prem.plan ORDER BY loss_ratio_pct DESC;

-- Q5.2 Loss ratio by city tier
WITH prem AS (
  SELECT m.city_tier, SUM(pp.amount_paid) AS premium_collected
  FROM premium_payments pp JOIN policies p ON p.policy_id = pp.policy_id JOIN members m ON m.member_id = p.member_id GROUP BY m.city_tier),
clm AS (
  SELECT m.city_tier, SUM(c.approved_amount) AS claims_paid
  FROM claims c JOIN members m ON m.member_id = c.member_id GROUP BY m.city_tier)
SELECT prem.city_tier, prem.premium_collected, clm.claims_paid,
       ROUND(100.0 * clm.claims_paid / prem.premium_collected, 1) AS loss_ratio_pct
FROM prem JOIN clm USING (city_tier) ORDER BY 1;

-- Q5.3 Premium collection buckets
SELECT CASE
         WHEN paid_date IS NULL THEN '4. Unpaid'
         WHEN paid_date - due_date <= 5 THEN '1. On time (within 5 days)'
         WHEN paid_date - due_date <= 30 THEN '2. Late 6-30 days'
         ELSE '3. Very late 30+ days' END AS bucket,
       COUNT(*) AS instalments,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct,
       SUM(amount_due) FILTER (WHERE paid_date IS NULL) AS amount_outstanding
FROM premium_payments GROUP BY 1 ORDER BY 1;

-- Q5.4 Renewal rate by sales channel
SELECT m.sales_channel,
       COUNT(*) FILTER (WHERE p.status = 'Renewed') AS renewed,
       COUNT(*) FILTER (WHERE p.status = 'Lapsed')  AS lapsed,
       ROUND(100.0 * COUNT(*) FILTER (WHERE p.status = 'Renewed') / COUNT(*) FILTER (WHERE p.status IN ('Renewed','Lapsed')), 1) AS renewal_rate_pct
FROM policies p JOIN members m ON m.member_id = p.member_id
GROUP BY m.sales_channel ORDER BY renewal_rate_pct DESC;

-- Q5.5 Do late payers lapse more?
WITH payer AS (
  SELECT policy_id, BOOL_OR(paid_date - due_date > 30 OR paid_date IS NULL) AS ever_very_late
  FROM premium_payments GROUP BY policy_id)
SELECT CASE WHEN payer.ever_very_late THEN 'Paid very late at least once' ELSE 'Always paid within 30 days' END AS payer_type,
       COUNT(*) AS policies,
       ROUND(100.0 * COUNT(*) FILTER (WHERE p.status = 'Renewed') / COUNT(*), 1) AS renewal_rate_pct
FROM policies p JOIN payer ON payer.policy_id = p.policy_id
WHERE p.status IN ('Renewed','Lapsed')
GROUP BY 1 ORDER BY 1;
