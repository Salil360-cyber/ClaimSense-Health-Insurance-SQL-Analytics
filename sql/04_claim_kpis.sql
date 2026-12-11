-- ClaimSense | 04_claim_kpis.sql

-- Q4.1 Headline numbers
SELECT COUNT(*) AS claims,
       SUM(claimed_amount) AS total_claimed,
       SUM(approved_amount) AS total_approved,
       ROUND(AVG(claimed_amount)) AS avg_claimed,
       ROUND(100.0 * SUM(approved_amount) / SUM(claimed_amount) FILTER (WHERE claim_status <> 'Pending'), 1) AS paid_pct_of_claimed
FROM claims;

-- Q4.2 Status mix
SELECT claim_status, COUNT(*) AS claims,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct
FROM claims GROUP BY claim_status ORDER BY claims DESC;

-- Q4.3 Claims per month (2025)
SELECT DATE_TRUNC('month', admission_date)::DATE AS month, COUNT(*) AS claims, SUM(approved_amount) AS approved
FROM claims WHERE admission_date >= '2025-01-01' GROUP BY 1 ORDER BY 1;

-- Q4.4 Cashless vs reimbursement
SELECT claim_type, COUNT(*) AS claims, ROUND(AVG(claimed_amount)) AS avg_claimed,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS share_pct
FROM claims GROUP BY claim_type;

-- Q4.5 By diagnosis category
SELECT d.category, COUNT(*) AS claims, ROUND(AVG(c.claimed_amount)) AS avg_claimed,
       SUM(c.approved_amount) AS total_approved,
       ROUND(100.0 * COUNT(*) FILTER (WHERE c.claim_status = 'Rejected') / COUNT(*) FILTER (WHERE c.claim_status <> 'Pending'), 1) AS rejection_rate_pct
FROM claims c JOIN diagnoses d ON d.diag_code = c.diag_code
GROUP BY d.category ORDER BY total_approved DESC;

-- Q4.6 Rejection reasons
SELECT rejection_reason, COUNT(*) AS claims, SUM(claimed_amount) AS amount_rejected
FROM claims WHERE claim_status = 'Rejected' GROUP BY rejection_reason ORDER BY claims DESC;
