-- =====================================================================
-- UPI Payment Transaction Analysis: SQL Query Suite & Power BI Dashboard
-- Author: Pashupati Nath Vidyarthi
-- Purpose: Portfolio project for Graduate Trainee - Intern (Analytics)
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. DATABASE & SCHEMA
-- ---------------------------------------------------------------------
CREATE DATABASE IF NOT EXISTS phonepe_analytics;
USE phonepe_analytics;

DROP TABLE IF EXISTS transactions;
DROP TABLE IF EXISTS users;

CREATE TABLE users (
    user_id      INT PRIMARY KEY,
    signup_date  DATE NOT NULL,
    city         VARCHAR(50) NOT NULL
);

CREATE TABLE transactions (
    txn_id       INT PRIMARY KEY,
    user_id      INT NOT NULL,
    txn_date     DATE NOT NULL,
    amount       DECIMAL(10,2) NOT NULL,
    txn_type     VARCHAR(20) NOT NULL,   -- P2P / P2M / Recharge / Bill Pay
    status       VARCHAR(10) NOT NULL,   -- Success / Failed
    city         VARCHAR(50) NOT NULL,
    FOREIGN KEY (user_id) REFERENCES users(user_id)
);

-- ---------------------------------------------------------------------
-- 2. LOAD DATA
-- Use MySQL Workbench "Table Data Import Wizard" on users.csv and
-- transactions.csv, OR run the LOAD DATA queries below (edit path,
-- and enable local_infile if needed: SET GLOBAL local_infile = 1;)
-- ---------------------------------------------------------------------

-- LOAD DATA LOCAL INFILE '/path/to/users.csv'
-- INTO TABLE users
-- FIELDS TERMINATED BY ',' ENCLOSED BY '"'
-- LINES TERMINATED BY '\n'
-- IGNORE 1 ROWS;

-- LOAD DATA LOCAL INFILE '/path/to/transactions.csv'
-- INTO TABLE transactions
-- FIELDS TERMINATED BY ',' ENCLOSED BY '"'
-- LINES TERMINATED BY '\n'
-- IGNORE 1 ROWS;


-- =====================================================================
-- 3. ANALYTICAL QUERIES
-- =====================================================================

-- ---------------------------------------------------------------------
-- Q1. Overall transaction volume and success rate
-- Why it matters: North-star health metric for any payments platform.
-- ---------------------------------------------------------------------
SELECT
    COUNT(*)                                             AS total_transactions,
    SUM(CASE WHEN status = 'Success' THEN 1 ELSE 0 END)  AS successful_transactions,
    ROUND(
        SUM(CASE WHEN status = 'Success' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2
    )                                                     AS success_rate_pct
FROM transactions;


-- ---------------------------------------------------------------------
-- Q2. Success rate by transaction type
-- Why it matters: Pinpoints which product (Recharge, P2M, etc.) has
-- the weakest reliability and needs engineering/ops attention.
-- ---------------------------------------------------------------------
SELECT
    txn_type,
    COUNT(*)                                                AS total_txns,
    SUM(CASE WHEN status = 'Success' THEN 1 ELSE 0 END)     AS success_txns,
    ROUND(
        SUM(CASE WHEN status = 'Success' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2
    )                                                        AS success_rate_pct
FROM transactions
GROUP BY txn_type
ORDER BY success_rate_pct ASC;


-- ---------------------------------------------------------------------
-- Q3. Top 5 cities by total transaction amount
-- Why it matters: Identifies where GMV is concentrated -> guides
-- regional marketing / merchant onboarding spend.
-- ---------------------------------------------------------------------
SELECT
    city,
    COUNT(*)              AS total_txns,
    ROUND(SUM(amount), 2) AS total_amount
FROM transactions
WHERE status = 'Success'
GROUP BY city
ORDER BY total_amount DESC
LIMIT 5;


-- ---------------------------------------------------------------------
-- Q4. Monthly transaction trend across 2025
-- Why it matters: Shows seasonality / growth trajectory across the year.
-- ---------------------------------------------------------------------
SELECT
    DATE_FORMAT(txn_date, '%Y-%m') AS txn_month,
    COUNT(*)                       AS total_txns,
    ROUND(SUM(amount), 2)          AS total_amount
FROM transactions
WHERE status = 'Success'
GROUP BY txn_month
ORDER BY txn_month;


-- ---------------------------------------------------------------------
-- Q5. Top 10 users by total spend
-- Why it matters: Classic "power user" identification for loyalty /
-- premium feature targeting.
-- ---------------------------------------------------------------------
SELECT
    u.user_id,
    u.city,
    COUNT(t.txn_id)        AS total_txns,
    ROUND(SUM(t.amount), 2) AS total_spend
FROM users u
JOIN transactions t ON u.user_id = t.user_id
WHERE t.status = 'Success'
GROUP BY u.user_id, u.city
ORDER BY total_spend DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- Q6. Users who signed up but NEVER transacted
-- Why it matters: Dormant/onboarded-but-unconverted users — a key
-- churn/activation funnel signal. Classic anti-join pattern.
-- ---------------------------------------------------------------------
SELECT
    u.user_id,
    u.signup_date,
    u.city
FROM users u
LEFT JOIN transactions t ON u.user_id = t.user_id
WHERE t.txn_id IS NULL;

-- Equivalent NOT EXISTS version (functionally identical, often faster on large data):
-- SELECT u.user_id, u.signup_date, u.city
-- FROM users u
-- WHERE NOT EXISTS (
--     SELECT 1 FROM transactions t WHERE t.user_id = u.user_id
-- );


-- ---------------------------------------------------------------------
-- Q7. Running (cumulative) total of daily transaction amount
-- Why it matters: Cumulative GMV tracking — used in growth/finance
-- dashboards. Demonstrates window function usage.
-- ---------------------------------------------------------------------
SELECT
    txn_date,
    ROUND(SUM(amount), 2) AS daily_amount,
    ROUND(
        SUM(SUM(amount)) OVER (ORDER BY txn_date), 2
    )                      AS running_total
FROM transactions
WHERE status = 'Success'
GROUP BY txn_date
ORDER BY txn_date;


-- ---------------------------------------------------------------------
-- Q8. Rank users by total spend within each city
-- Why it matters: Lets city-level teams identify their local top
-- spenders for regional campaigns. Demonstrates PARTITION BY.
-- ---------------------------------------------------------------------
SELECT
    user_id,
    city,
    total_spend,
    RANK() OVER (PARTITION BY city ORDER BY total_spend DESC) AS city_rank
FROM (
    SELECT
        u.user_id,
        u.city,
        ROUND(SUM(t.amount), 2) AS total_spend
    FROM users u
    JOIN transactions t ON u.user_id = t.user_id
    WHERE t.status = 'Success'
    GROUP BY u.user_id, u.city
) user_totals
ORDER BY city, city_rank;


-- ---------------------------------------------------------------------
-- Q9. Month-over-month growth in transaction volume
-- Why it matters: MoM growth % is a standard business review metric.
-- Demonstrates LAG() window function.
-- ---------------------------------------------------------------------
WITH monthly AS (
    SELECT
        DATE_FORMAT(txn_date, '%Y-%m') AS txn_month,
        COUNT(*)                       AS total_txns
    FROM transactions
    WHERE status = 'Success'
    GROUP BY txn_month
)
SELECT
    txn_month,
    total_txns,
    LAG(total_txns) OVER (ORDER BY txn_month)                       AS prev_month_txns,
    ROUND(
        (total_txns - LAG(total_txns) OVER (ORDER BY txn_month)) * 100.0
        / LAG(total_txns) OVER (ORDER BY txn_month), 2
    )                                                                 AS mom_growth_pct
FROM monthly
ORDER BY txn_month;


-- ---------------------------------------------------------------------
-- Q10. Average transaction value by type and status
-- Why it matters: Checks whether failed transactions skew toward
-- high or low ticket sizes (useful for fraud/risk hypotheses).
-- ---------------------------------------------------------------------
SELECT
    txn_type,
    status,
    COUNT(*)                AS txn_count,
    ROUND(AVG(amount), 2)   AS avg_amount
FROM transactions
GROUP BY txn_type, status
ORDER BY txn_type, status;
