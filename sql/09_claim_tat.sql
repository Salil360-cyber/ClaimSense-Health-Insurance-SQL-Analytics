-- ClaimSense | 09_claim_tat.sql

-- Q9.1 Decision time: cashless in hours, reimbursement in days
SELECT claim_type, COUNT(*) AS decided,
       ROUND(AVG(EXTRACT(EPOCH FROM decided_at - submitted_at) / 3600)::NUMERIC, 1) AS avg_hours,
       ROUND(AVG(EXTRACT(EPOCH FROM decided_at - submitted_at) / 86400)::NUMERIC, 1) AS avg_days,
       ROUND(100.0 * COUNT(*) FILTER (WHERE claim_type = 'Cashless' AND decided_at - submitted_at <= INTERVAL '3 hours') / COUNT(*), 1) AS cashless_within_3h_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE claim_type = 'Reimbursement' AND decided_at - submitted_at <= INTERVAL '30 days') / COUNT(*), 1) AS reimb_within_30d_pct
FROM claims WHERE decided_at IS NOT NULL GROUP BY claim_type;

-- Q9.2 Time spent in each stage (reimbursement claims)
WITH s AS (
  SELECT l.claim_id, l.status, l.changed_at,
         LEAD(l.changed_at) OVER (PARTITION BY l.claim_id ORDER BY l.changed_at, l.log_id) AS next_change
  FROM claim_status_log l JOIN claims c ON c.claim_id = l.claim_id
  WHERE c.claim_type = 'Reimbursement')
SELECT status AS stage, COUNT(*) AS times,
       ROUND(AVG(EXTRACT(EPOCH FROM next_change - changed_at) / 86400)::NUMERIC, 1) AS avg_days_in_stage
FROM s WHERE next_change IS NOT NULL GROUP BY status ORDER BY avg_days_in_stage DESC;

-- Q9.3 Does a document query slow the claim down?
WITH q AS (SELECT DISTINCT claim_id FROM claim_status_log WHERE status = 'Query raised')
SELECT CASE WHEN q.claim_id IS NULL THEN 'No query' ELSE 'Query raised' END AS path,
       COUNT(*) AS claims,
       ROUND(AVG(EXTRACT(EPOCH FROM c.decided_at - c.submitted_at) / 86400)::NUMERIC, 1) AS avg_days_to_decision
FROM claims c LEFT JOIN q ON q.claim_id = c.claim_id
WHERE c.claim_type = 'Reimbursement' AND c.decided_at IS NOT NULL GROUP BY 1 ORDER BY 1;
