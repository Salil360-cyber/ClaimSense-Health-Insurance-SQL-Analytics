-- ClaimSense | 10_views_indexes_function.sql

-- Q10.1 View for dashboards
CREATE OR REPLACE VIEW vw_claims_enriched AS
SELECT c.*, p.plan, p.sum_insured, m.city, m.city_tier, m.sales_channel, m.gender,
       DATE_PART('year', AGE(c.admission_date, m.date_of_birth))::INT AS age_at_admission,
       h.hospital_name, h.is_network, d.diagnosis, d.category,
       c.discharge_date - c.admission_date AS length_of_stay
FROM claims c
JOIN policies p ON p.policy_id = c.policy_id
JOIN members m ON m.member_id = c.member_id
JOIN hospitals h ON h.hospital_id = c.hospital_id
JOIN diagnoses d ON d.diag_code = c.diag_code;
SELECT COUNT(*) AS rows_in_view, ROUND(AVG(age_at_admission), 1) AS avg_age FROM vw_claims_enriched;

-- Q10.2 Function
CREATE OR REPLACE FUNCTION loss_ratio(p_plan TEXT) RETURNS NUMERIC AS $$
  SELECT ROUND(100.0 *
    (SELECT SUM(c.approved_amount) FROM claims c JOIN policies p ON p.policy_id = c.policy_id WHERE p.plan = p_plan) /
    (SELECT SUM(pp.amount_paid) FROM premium_payments pp JOIN policies p ON p.policy_id = pp.policy_id WHERE p.plan = p_plan), 1);
$$ LANGUAGE sql STABLE;
SELECT loss_ratio('Silver') AS silver, loss_ratio('Gold') AS gold, loss_ratio('Platinum') AS platinum;

-- Q10.3 Index on the payments lookup column (compare EXPLAIN ANALYZE before and after)
EXPLAIN ANALYZE SELECT * FROM premium_payments WHERE policy_id = 'P000123';
CREATE INDEX IF NOT EXISTS idx_payments_policy ON premium_payments(policy_id);
CREATE INDEX IF NOT EXISTS idx_claims_member   ON claims(member_id);
CREATE INDEX IF NOT EXISTS idx_claims_policy   ON claims(policy_id);
CREATE INDEX IF NOT EXISTS idx_claims_hospital ON claims(hospital_id);
CREATE INDEX IF NOT EXISTS idx_log_claim       ON claim_status_log(claim_id);
EXPLAIN ANALYZE SELECT * FROM premium_payments WHERE policy_id = 'P000123';
