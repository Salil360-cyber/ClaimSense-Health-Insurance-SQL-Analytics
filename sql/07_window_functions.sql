-- ClaimSense | 07_window_functions.sql

-- Q7.1 Monthly paid claims: running total and month-on-month change (2025)
WITH m AS (
  SELECT DATE_TRUNC('month', admission_date)::DATE AS month, SUM(approved_amount) AS approved
  FROM claims WHERE admission_date >= '2025-01-01' GROUP BY 1)
SELECT month, approved,
       SUM(approved) OVER (ORDER BY month) AS running_total,
       LAG(approved) OVER (ORDER BY month) AS prev_month,
       ROUND(100.0 * (approved - LAG(approved) OVER (ORDER BY month)) / LAG(approved) OVER (ORDER BY month), 1) AS mom_change_pct
FROM m ORDER BY month;

-- Q7.2 Each member's claims in order, with gap since previous claim
SELECT member_id, claim_id, admission_date,
       ROW_NUMBER() OVER (PARTITION BY member_id ORDER BY admission_date, claim_id) AS claim_no,
       admission_date - LAG(admission_date) OVER (PARTITION BY member_id ORDER BY admission_date, claim_id) AS days_since_prev
FROM claims WHERE member_id = (SELECT member_id FROM claims GROUP BY member_id ORDER BY COUNT(*) DESC, member_id LIMIT 1)
ORDER BY admission_date;

-- Q7.3 Quartiles of claimants by amount
WITH mem AS (SELECT member_id, SUM(claimed_amount) AS total_claimed FROM claims GROUP BY member_id),
q AS (SELECT *, NTILE(4) OVER (ORDER BY total_claimed DESC) AS quartile FROM mem)
SELECT quartile, COUNT(*) AS members, SUM(total_claimed) AS claimed,
       ROUND(100.0 * SUM(total_claimed) / SUM(SUM(total_claimed)) OVER (), 1) AS share_pct
FROM q GROUP BY quartile ORDER BY quartile;
