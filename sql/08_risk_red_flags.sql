-- ClaimSense | 08_risk_red_flags.sql

-- Q8.1 Claims within 30 days of policy start that were still paid
SELECT COUNT(*) AS early_claims,
       COUNT(*) FILTER (WHERE c.claim_status IN ('Approved','Partially approved')) AS early_and_paid,
       SUM(c.approved_amount) FILTER (WHERE c.claim_status IN ('Approved','Partially approved') AND d.category <> 'Infectious') AS paid_non_infectious_amount,
       COUNT(*) FILTER (WHERE c.claim_status IN ('Approved','Partially approved') AND d.category <> 'Infectious') AS paid_non_infectious
FROM claims c JOIN policies p ON p.policy_id = c.policy_id JOIN diagnoses d ON d.diag_code = c.diag_code
WHERE c.admission_date - p.start_date < 30;

-- Q8.2 Members with 3 claims inside 60 days
WITH s AS (
  SELECT member_id, admission_date,
         LAG(admission_date, 2) OVER (PARTITION BY member_id ORDER BY admission_date, claim_id) AS two_claims_ago
  FROM claims)
SELECT COUNT(DISTINCT member_id) AS members_flagged
FROM s WHERE admission_date - two_claims_ago <= 60;

-- Q8.3 Hospitals charging far above their city average (min 20 claims)
WITH h AS (
  SELECT hs.hospital_id, hs.hospital_name, hs.city, COUNT(*) AS claims, AVG(c.claimed_amount) AS avg_claim
  FROM claims c JOIN hospitals hs ON hs.hospital_id = c.hospital_id GROUP BY hs.hospital_id, hs.hospital_name, hs.city),
x AS (SELECT *, AVG(avg_claim) OVER (PARTITION BY city) AS city_avg FROM h)
SELECT hospital_name, city, claims, ROUND(avg_claim) AS avg_claim, ROUND(city_avg) AS city_avg,
       ROUND(avg_claim / city_avg, 2) AS ratio
FROM x WHERE claims >= 20 AND avg_claim / city_avg > 2 ORDER BY ratio DESC;

-- Q8.4 Weekend admission share by hospital (top 5, min 20 claims)
SELECT h.hospital_name, COUNT(*) AS claims,
       ROUND(100.0 * COUNT(*) FILTER (WHERE EXTRACT(DOW FROM c.admission_date) IN (0, 6)) / COUNT(*), 1) AS weekend_pct
FROM claims c JOIN hospitals h ON h.hospital_id = c.hospital_id
GROUP BY h.hospital_name HAVING COUNT(*) >= 20 ORDER BY weekend_pct DESC LIMIT 5;

-- Q8.5 Overall weekend share
SELECT ROUND(100.0 * COUNT(*) FILTER (WHERE EXTRACT(DOW FROM admission_date) IN (0, 6)) / COUNT(*), 1) AS weekend_pct FROM claims;
