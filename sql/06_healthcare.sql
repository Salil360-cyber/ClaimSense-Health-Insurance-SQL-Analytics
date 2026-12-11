-- ClaimSense | 06_healthcare.sql

-- Q6.1 Length of stay vs expected
SELECT d.diagnosis, d.avg_los_days AS expected_days,
       ROUND(AVG(c.discharge_date - c.admission_date), 1) AS actual_avg_days, COUNT(*) AS claims
FROM claims c JOIN diagnoses d ON d.diag_code = c.diag_code
GROUP BY d.diagnosis, d.avg_los_days ORDER BY actual_avg_days DESC LIMIT 5;

-- Q6.2 Median and 90th percentile claim by category
SELECT d.category,
       PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY c.claimed_amount)::INTEGER AS median_claim,
       PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY c.claimed_amount)::INTEGER AS p90_claim
FROM claims c JOIN diagnoses d ON d.diag_code = c.diag_code
GROUP BY d.category ORDER BY median_claim DESC;

-- Q6.3 Top 3 hospitals per city by approved amount (Mumbai shown)
WITH h AS (
  SELECT hs.city, hs.hospital_name, SUM(c.approved_amount) AS approved, COUNT(*) AS claims,
         DENSE_RANK() OVER (PARTITION BY hs.city ORDER BY SUM(c.approved_amount) DESC NULLS LAST) AS rnk
  FROM claims c JOIN hospitals hs ON hs.hospital_id = c.hospital_id
  GROUP BY hs.city, hs.hospital_name)
SELECT * FROM h WHERE rnk <= 3 AND city = 'Mumbai' ORDER BY rnk;

-- Q6.4 Network vs non-network hospitals
SELECT CASE WHEN h.is_network THEN 'Network' ELSE 'Non-network' END AS hospital_group,
       COUNT(*) AS claims, ROUND(AVG(c.claimed_amount)) AS avg_claimed,
       ROUND(100.0 * COUNT(*) FILTER (WHERE c.claim_type = 'Cashless') / COUNT(*), 1) AS cashless_pct
FROM claims c JOIN hospitals h ON h.hospital_id = c.hospital_id GROUP BY 1;
