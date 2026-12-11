-- ClaimSense: health insurance claims analytics (PostgreSQL)
-- Run this whole file once in the claimsense database (pgAdmin: Query Tool -> Open file -> Execute F5).

DROP TABLE IF EXISTS claim_status_log, claims_raw_dec2025, claims, premium_payments, policies, members, hospitals, diagnoses CASCADE;

CREATE TABLE hospitals (
    hospital_id    VARCHAR(10) PRIMARY KEY,
    hospital_name  VARCHAR(120) NOT NULL,
    city           VARCHAR(40)  NOT NULL,
    state          VARCHAR(40)  NOT NULL,
    hospital_type  VARCHAR(20)  NOT NULL,
    is_network     BOOLEAN      NOT NULL,
    beds           INTEGER
);

CREATE TABLE diagnoses (
    diag_code      VARCHAR(5) PRIMARY KEY,
    diagnosis      VARCHAR(60) NOT NULL,
    category       VARCHAR(30) NOT NULL,
    avg_los_days   INTEGER
);

CREATE TABLE members (
    member_id      VARCHAR(10) PRIMARY KEY,
    full_name      VARCHAR(60) NOT NULL,
    gender         CHAR(1),
    date_of_birth  DATE,
    city           VARCHAR(40),
    state          VARCHAR(40),
    city_tier      VARCHAR(10),
    join_date      DATE,
    sales_channel  VARCHAR(20)
);

CREATE TABLE policies (
    policy_id      VARCHAR(10) PRIMARY KEY,
    member_id      VARCHAR(10) NOT NULL REFERENCES members(member_id),
    plan           VARCHAR(10) NOT NULL,
    sum_insured    INTEGER     NOT NULL,
    annual_premium INTEGER     NOT NULL,
    start_date     DATE        NOT NULL,
    end_date       DATE        NOT NULL,
    status         VARCHAR(12) NOT NULL,
    cancel_date    DATE
);

CREATE TABLE premium_payments (
    payment_id     VARCHAR(12) PRIMARY KEY,
    policy_id      VARCHAR(10) NOT NULL REFERENCES policies(policy_id),
    instalment_no  SMALLINT    NOT NULL,
    due_date       DATE        NOT NULL,
    amount_due     INTEGER     NOT NULL,
    paid_date      DATE,
    amount_paid    INTEGER,
    payment_mode   VARCHAR(15)
);

CREATE TABLE claims (
    claim_id         VARCHAR(10) PRIMARY KEY,
    policy_id        VARCHAR(10) NOT NULL REFERENCES policies(policy_id),
    member_id        VARCHAR(10) NOT NULL REFERENCES members(member_id),
    hospital_id      VARCHAR(10) NOT NULL REFERENCES hospitals(hospital_id),
    diag_code        VARCHAR(5)  NOT NULL REFERENCES diagnoses(diag_code),
    admission_date   DATE        NOT NULL,
    discharge_date   DATE        NOT NULL,
    claim_type       VARCHAR(15) NOT NULL,
    claimed_amount   INTEGER     NOT NULL,
    approved_amount  INTEGER,
    claim_status     VARCHAR(20) NOT NULL,
    rejection_reason VARCHAR(40),
    submitted_at     TIMESTAMP   NOT NULL,
    decided_at       TIMESTAMP
);

-- Every status change of every claim. No foreign key on purpose:
-- it already holds December 2025 claims that you load in Part 3.
CREATE TABLE claim_status_log (
    log_id      INTEGER PRIMARY KEY,
    claim_id    VARCHAR(10) NOT NULL,
    status      VARCHAR(20) NOT NULL,
    changed_at  TIMESTAMP   NOT NULL
);

-- December 2025 feed exactly as it arrived: everything is text and messy.
CREATE TABLE claims_raw_dec2025 (
    claim_id TEXT, policy_id TEXT, member_id TEXT, hospital_id TEXT, diag_code TEXT,
    admission_date TEXT, discharge_date TEXT, claim_type TEXT, claimed_amount TEXT,
    approved_amount TEXT, claim_status TEXT, rejection_reason TEXT, submitted_at TEXT, decided_at TEXT
);
