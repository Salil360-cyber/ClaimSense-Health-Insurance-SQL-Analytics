-- ClaimSense | 03_clean_december_feed.sql

-- Q3.1 Raw feed: rows, unique claims, duplicates
SELECT COUNT(*) AS raw_rows, COUNT(DISTINCT claim_id) AS unique_claims, COUNT(*) - COUNT(DISTINCT claim_id) AS duplicate_rows
FROM claims_raw_dec2025;

-- Q3.2 Messy values
SELECT claim_status, COUNT(*) FROM claims_raw_dec2025 GROUP BY claim_status ORDER BY 2 DESC;

-- Q3.3 Clean preview
WITH cleaned AS (
  SELECT
    TRIM(claim_id) AS claim_id, TRIM(policy_id) AS policy_id, TRIM(member_id) AS member_id,
    UPPER(TRIM(hospital_id)) AS hospital_id,
    UPPER(TRIM(diag_code)) AS diag_code,
    CASE WHEN admission_date ~ '^\d{2}-\d{2}-\d{4}$' THEN TO_DATE(admission_date, 'DD-MM-YYYY')
         WHEN admission_date ~ '^\d{4}/\d{2}/\d{2}$' THEN TO_DATE(admission_date, 'YYYY/MM/DD')
         ELSE admission_date::DATE END AS admission_date,
    CASE WHEN discharge_date ~ '^\d{2}-\d{2}-\d{4}$' THEN TO_DATE(discharge_date, 'DD-MM-YYYY')
         WHEN discharge_date ~ '^\d{4}/\d{2}/\d{2}$' THEN TO_DATE(discharge_date, 'YYYY/MM/DD')
         ELSE discharge_date::DATE END AS discharge_date,
    INITCAP(TRIM(claim_type)) AS claim_type,
    REGEXP_REPLACE(claimed_amount, '[^0-9]', '', 'g')::INTEGER AS claimed_amount,
    NULLIF(REGEXP_REPLACE(approved_amount, '[^0-9]', '', 'g'), '')::INTEGER AS approved_amount,
    UPPER(LEFT(TRIM(claim_status), 1)) || LOWER(SUBSTRING(TRIM(claim_status) FROM 2)) AS claim_status,
    NULLIF(TRIM(rejection_reason), '') AS rejection_reason,
    submitted_at::TIMESTAMP AS submitted_at,
    NULLIF(TRIM(decided_at), '')::TIMESTAMP AS decided_at,
    ROW_NUMBER() OVER (PARTITION BY TRIM(claim_id) ORDER BY submitted_at) AS rn
  FROM claims_raw_dec2025
)
SELECT claim_status, claim_type, COUNT(*) FROM cleaned WHERE rn = 1 GROUP BY 1, 2 ORDER BY 1, 2;

-- Q3.4 Insert clean December claims
INSERT INTO claims
SELECT claim_id, policy_id, member_id, hospital_id, diag_code, admission_date, discharge_date, claim_type,
       claimed_amount, approved_amount, claim_status, rejection_reason, submitted_at, decided_at
FROM (
  SELECT
    TRIM(claim_id) AS claim_id, TRIM(policy_id) AS policy_id, TRIM(member_id) AS member_id,
    UPPER(TRIM(hospital_id)) AS hospital_id, UPPER(TRIM(diag_code)) AS diag_code,
    CASE WHEN admission_date ~ '^\d{2}-\d{2}-\d{4}$' THEN TO_DATE(admission_date, 'DD-MM-YYYY')
         WHEN admission_date ~ '^\d{4}/\d{2}/\d{2}$' THEN TO_DATE(admission_date, 'YYYY/MM/DD')
         ELSE admission_date::DATE END AS admission_date,
    CASE WHEN discharge_date ~ '^\d{2}-\d{2}-\d{4}$' THEN TO_DATE(discharge_date, 'DD-MM-YYYY')
         WHEN discharge_date ~ '^\d{4}/\d{2}/\d{2}$' THEN TO_DATE(discharge_date, 'YYYY/MM/DD')
         ELSE discharge_date::DATE END AS discharge_date,
    INITCAP(TRIM(claim_type)) AS claim_type,
    REGEXP_REPLACE(claimed_amount, '[^0-9]', '', 'g')::INTEGER AS claimed_amount,
    NULLIF(REGEXP_REPLACE(approved_amount, '[^0-9]', '', 'g'), '')::INTEGER AS approved_amount,
    UPPER(LEFT(TRIM(claim_status), 1)) || LOWER(SUBSTRING(TRIM(claim_status) FROM 2)) AS claim_status,
    NULLIF(TRIM(rejection_reason), '') AS rejection_reason,
    submitted_at::TIMESTAMP AS submitted_at,
    NULLIF(TRIM(decided_at), '')::TIMESTAMP AS decided_at,
    ROW_NUMBER() OVER (PARTITION BY TRIM(claim_id) ORDER BY submitted_at) AS rn
  FROM claims_raw_dec2025
) t
WHERE rn = 1;

-- Q3.5 After load
SELECT (SELECT COUNT(*) FROM claims) AS total_claims,
       (SELECT COUNT(*) FROM claims WHERE admission_date >= '2025-12-01') AS december_claims,
       (SELECT COUNT(DISTINCT l.claim_id) FROM claim_status_log l LEFT JOIN claims c ON c.claim_id = l.claim_id WHERE c.claim_id IS NULL) AS log_claims_missing;
