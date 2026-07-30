# UPI Payment Transaction Analysis: SQL Query Suite & Power BI Dashboard

A portfolio project built for the **Graduate Trainee - Intern (Analytics)** role, simulating a UPI payments platform's 2025 transaction data. Combines an interview-grade MySQL query suite with an interactive Power BI dashboard for end-to-end analytics — from raw data to business insight.

<!-- Add a screenshot of your finished Power BI dashboard here before pushing to GitHub: -->
<!-- ![Dashboard Preview](images/dashboard_screenshot.png) -->


## Problem Statement
Digital payment platforms like PhonePe process millions of transactions daily across P2P transfers, merchant payments, recharges, and bill payments. This project simulates a year (2025) of such activity and answers the core analytical questions a payments/analytics team tracks: success rates, growth trends, user spend behavior, churn, and city-level performance.

## Project Structure
```
upi-payment-transaction-analysis-sql-powerbi/
├── README.md
├── sql/
│   └── upi_transaction_analysis_sql_suite.sql   # Schema (DDL) + 10 documented queries
├── data/
│   ├── users.csv                                 # 2,000 synthetic users
│   └── transactions.csv                          # 10,000 synthetic transactions (2025)
├── scripts/
│   └── generate_data.py                          # Reproducible synthetic data generator
├── powerbi/
│   └── upi_transaction_dashboard.pbix             # Power BI dashboard (add your saved .pbix here)
└── images/
    └── dashboard_screenshot.png                   # Dashboard screenshot (add for README preview)
```

## Schema

**users**
| Column | Type | Description |
|---|---|---|
| user_id | INT (PK) | Unique user identifier |
| signup_date | DATE | Date user joined (2025) |
| city | VARCHAR | User's city |

**transactions**
| Column | Type | Description |
|---|---|---|
| txn_id | INT (PK) | Unique transaction identifier |
| user_id | INT (FK) | References users.user_id |
| txn_date | DATE | Transaction date (2025) |
| amount | DECIMAL | Transaction amount (₹) |
| txn_type | VARCHAR | P2P / P2M / Recharge / Bill Pay |
| status | VARCHAR | Success / Failed |
| city | VARCHAR | City where transaction occurred |

Dataset design notes: failure rates are intentionally varied by transaction type (Recharge ~12%, Bill Pay ~9%, P2M ~7%, P2P ~5%) and ~8% of users never transact after signup — both are deliberate so the failure-rate and anti-join queries return realistic, non-trivial insights rather than flat numbers.

## How to Run
1. Open MySQL Workbench (or any MySQL client).
2. Run the `CREATE DATABASE` / `CREATE TABLE` statements at the top of `sql/upi_transaction_analysis_sql_suite.sql`.
3. Import `data/users.csv` and `data/transactions.csv` using Workbench's **Table Data Import Wizard** (right-click table → Table Data Import Wizard), or uncomment and edit the `LOAD DATA LOCAL INFILE` statements in the SQL file with your local file paths.
4. Run the 10 queries in `sql/upi_transaction_analysis_sql_suite.sql` individually to reproduce the results below.
5. Optional: connect Power BI Desktop to the same MySQL database (`phonepe_analytics`) to rebuild/extend the dashboard — see `powerbi/` folder.

## Key Insights (from this dataset)
- **Overall success rate:** ~92.6% across all transactions.
- **Recharge has the weakest reliability** — its failure rate is noticeably higher than P2P/P2M, consistent with real-world telecom-gateway timeout issues.
- **~8-9% of signed-up users never transact** — a clear activation/onboarding gap worth flagging to a growth team.
- **Transaction volume grows month-over-month through 2025**, reflecting the organic-growth curve baked into the signup distribution.
- Metro cities (Mumbai, Delhi, Bengaluru) dominate total transaction value, as expected from population/UPI-penetration weighting.

## Skills Demonstrated
- DDL (table design, primary/foreign keys)
- Aggregation (GROUP BY, HAVING-ready structure)
- Anti-join patterns (LEFT JOIN + IS NULL, NOT EXISTS)
- Window functions (SUM() OVER, RANK() OVER PARTITION BY, LAG())
- CTEs (WITH clause)
- Business-first query design — every query is framed around a "why it matters" business question, not just SQL syntax practice

## Power BI Dashboard
Built on top of the same MySQL data model (`users` + `transactions`, connected live via MySQL connector), covering:
- KPI cards: total transactions, success rate, total amount
- Success/failure breakdown by transaction type
- Top 5 cities by transaction value
- Monthly transaction trend
- Top 10 users by spend
- Never-transacted (dormant) user count
- Running total of daily transaction amount
- City-wise user spend ranking (matrix)
- Month-over-month growth trend
- Average transaction value by type and status

DAX measures used: `Total Transactions`, `Success Rate %`, `Total Amount`, `Never Transacted`, `Running Total`, `MoM Growth %`, `Avg Amount`.

## Possible Extensions
- Add a `cashback_rewards` table and analyze campaign ROI
- Add cohort retention analysis (month-over-month user retention by signup cohort)
- Publish the Power BI dashboard to the Power BI Service and embed a link/screenshot in the repo
