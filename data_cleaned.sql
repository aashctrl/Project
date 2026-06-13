-- ============================================================
--  RETAIL CHAIN SALES ANALYSIS — COMPLETE MYSQL SCRIPT
--  Covers: Phase 1 (DB Setup) -> Phase 2 (Cleaning) -> Phase 3 (Analysis) -> Phase 4 (Reporting Queries)
-- ============================================================

-- ============================================================
-- PHASE 1: DATABASE SETUP
-- ============================================================

CREATE DATABASE IF NOT EXISTS retail_db;
USE retail_db;

-- Table 1: Raw Transactions
CREATE TABLE IF NOT EXISTS transactions (
    customer_id VARCHAR(10) NOT NULL,
    trans_date VARCHAR(15) NOT NULL,   -- raw string, converted later
    tran_amount DECIMAL(10,2) NOT NULL
    );

-- Table 2: Customer Response (Churn Label)
CREATE TABLE IF NOT EXISTS response (
    customer_id VARCHAR(10) NOT NULL PRIMARY KEY,
    response TINYINT(1) NOT NULL    -- 0 = churned, 1 = active
    );

-- Table 3: Cleaned & Merged Master Table (built from above two)
CREATE TABLE IF NOT EXISTS retail_master (
    customer_id VARCHAR(10) NOT NULL,
    trans_date DATE NOT NULL,
    tran_amount DECIMAL(10,2) NOT NULL,
    response TINYINT(1) NOT NULL,
    total_sales DECIMAL(10,2) GENERATED ALWAYS AS (tran_amount) STORED,
    trans_month TINYINT GENERATED ALWAYS AS (MONTH(trans_date)) STORED,
    trans_year SMALLINT GENERATED ALWAYS AS (YEAR(trans_date)) STORED,
    month_year VARCHAR(7) GENERATED ALWAYS AS (DATE_FORMAT(trans_date, '%Y-%m')) STORED,
    INDEX idx_customer (customer_id),
    INDEX idx_date (trans_date),
    INDEX idx_month_year (month_year)
);

SELECT * FROM retail_db.transactions;
SELECT * FROM retail_db.response;
SELECT * FROM retail_db.retail_master;
-- ============================================================
-- PHASE 2: DATA CLEANING & PREPARATION
-- ============================================================

-- 2.1 Check for missing values
SELECT
    SUM(CASE WHEN customer_id  IS NULL OR customer_id  = '' THEN 1 ELSE 0 END) AS missing_customer_id,
    SUM(CASE WHEN trans_date   IS NULL OR trans_date   = '' THEN 1 ELSE 0 END) AS missing_trans_date,
    SUM(CASE WHEN tran_amount  IS NULL THEN 1 ELSE 0 END) AS missing_tran_amount FROM transactions;

SELECT
    SUM(CASE WHEN customer_id IS NULL OR customer_id = '' THEN 1 ELSE 0 END) AS missing_customer_id,
    SUM(CASE WHEN response    IS NULL THEN 1 ELSE 0 END) AS missing_response FROM response;

-- 2.2 Check for duplicate transactions
SELECT customer_id, trans_date, tran_amount, COUNT(*) AS cnt
FROM transactions
GROUP BY customer_id, trans_date, tran_amount
HAVING cnt > 1;

-- 2.3 Check distinct values of response (should only be 0 or 1)
SELECT DISTINCT response FROM response;

-- 2.4 Check for negative or zero transaction amounts (invalid data)
SELECT * FROM transactions
WHERE tran_amount <= 0;

-- 2.5 Convert trans_date from string (e.g. '11-Feb-13') to proper DATE
--     and insert clean data into retail_master
INSERT INTO retail_master (customer_id, trans_date, tran_amount, response)
SELECT
    t.customer_id,
    STR_TO_DATE(t.trans_date, '%d-%b-%y')  AS trans_date,
    t.tran_amount,
    r.response
FROM transactions t
INNER JOIN response r
    ON t.customer_id = r.customer_id   -- INNER JOIN drops rows with no response match
WHERE t.tran_amount > 0
  AND t.trans_date IS NOT NULL
  AND t.trans_date <> '';

-- 2.6 Verify the master table
SELECT COUNT(*) AS total_rows FROM retail_master;
SELECT MIN(trans_date) AS earliest_date,
       MAX(trans_date) AS latest_date FROM retail_master;
SELECT COUNT(DISTINCT customer_id) AS unique_customers FROM retail_master;

-- 2.7 Outlier detection using Z-score equivalent in MySQL
--     Flags rows where tran_amount is more than 3 std deviations from the mean
SELECT *
FROM (
    SELECT *,
           ABS(tran_amount - AVG(tran_amount) OVER()) /
           STDDEV(tran_amount) OVER() AS z_score
    FROM retail_master
) z
WHERE z_score > 3;


-- ============================================================
-- PHASE 3: DATA ANALYSIS
-- ============================================================

-- ── 3.1 BASIC EXPLORATION ──────────────────────────────────

-- Total number of transactions
SELECT COUNT(*) AS total_transactions FROM retail_master;

-- Overall revenue
SELECT ROUND(SUM(tran_amount), 2) AS total_revenue FROM retail_master;

-- Average transaction value
SELECT ROUND(AVG(tran_amount), 2) AS avg_transaction FROM retail_master;

-- Revenue summary stats
SELECT
    ROUND(MIN(tran_amount), 2) AS min_amount,
    ROUND(MAX(tran_amount), 2) AS max_amount,
    ROUND(AVG(tran_amount), 2) AS avg_amount,
    ROUND(STDDEV(tran_amount), 2) AS std_amount
FROM retail_master;


-- ── 3.2 TIME-BASED ANALYSIS ───────────────────────────────

-- Monthly sales totals (Time Series)
SELECT
    month_year,
    ROUND(SUM(tran_amount), 2) AS monthly_revenue,
    COUNT(*) AS num_transactions
FROM retail_master
GROUP BY month_year
ORDER BY month_year;

-- Top 3 months by total sales (all years combined)
SELECT
    trans_month,
    ROUND(SUM(tran_amount), 2) AS total_sales
FROM retail_master
GROUP BY trans_month
ORDER BY total_sales DESC
LIMIT 3;

-- Yearly sales trend
SELECT
    trans_year,
    ROUND(SUM(tran_amount), 2) AS yearly_revenue,
    COUNT(*) AS num_transactions,
    COUNT(DISTINCT customer_id) AS unique_customers
FROM retail_master
GROUP BY trans_year
ORDER BY trans_year;

-- Month-over-Month revenue growth
SELECT
    month_year,
    ROUND(SUM(tran_amount), 2) AS revenue,
    ROUND(SUM(tran_amount) - LAG(SUM(tran_amount)) OVER (ORDER BY month_year), 2) AS mom_change,
    ROUND(
        (SUM(tran_amount) - LAG(SUM(tran_amount)) OVER (ORDER BY month_year))
        / LAG(SUM(tran_amount)) OVER (ORDER BY month_year) * 100
    , 2) AS mom_growth_pct
FROM retail_master
GROUP BY month_year
ORDER BY month_year;


-- ── 3.3 CUSTOMER ANALYSIS ─────────────────────────────────

-- Top 5 customers by number of transactions
SELECT
    customer_id,
    COUNT(*) AS transaction_count
FROM retail_master
GROUP BY customer_id
ORDER BY transaction_count DESC
LIMIT 5;

-- Top 5 customers by total spend
SELECT
    customer_id,
    ROUND(SUM(tran_amount), 2) AS total_spend
FROM retail_master
GROUP BY customer_id
ORDER BY total_spend DESC
LIMIT 5;

-- Average spend per customer
SELECT
    customer_id,
    ROUND(AVG(tran_amount), 2) AS avg_spend,
    COUNT(*) AS num_transactions
FROM retail_master
GROUP BY customer_id
ORDER BY avg_spend DESC
LIMIT 10;


-- ── 3.4 CHURN ANALYSIS ────────────────────────────────────

-- Count of active vs churned customers
SELECT
    CASE WHEN response = 1 THEN 'Active' ELSE 'Churned' END AS status,
    COUNT(DISTINCT customer_id) AS customer_count,
    ROUND(COUNT(DISTINCT customer_id) * 100.0 /
          SUM(COUNT(DISTINCT customer_id)) OVER(), 2) AS percentage
FROM retail_master
GROUP BY response;

-- Average spend: active vs churned
SELECT
    CASE WHEN response = 1 THEN 'Active' ELSE 'Churned' END AS status,
    ROUND(AVG(tran_amount), 2) AS avg_spend,
    ROUND(SUM(tran_amount), 2) AS total_spend,
    COUNT(*) AS num_transactions
FROM retail_master
GROUP BY response;

-- Churned customers who were previously high spenders (top 10)
SELECT
    customer_id,
    ROUND(SUM(tran_amount), 2) AS total_spend,
    COUNT(*) AS num_transactions
FROM retail_master
WHERE response = 0
GROUP BY customer_id
ORDER BY total_spend DESC
LIMIT 10;


-- ── 3.5 RFM SEGMENTATION ──────────────────────────────────

-- Build RFM table
WITH rfm_base AS (
    SELECT
        customer_id,
        MAX(trans_date) AS last_purchase_date,
        COUNT(*) AS frequency,
        ROUND(SUM(tran_amount), 2) AS monetary
    FROM retail_master
    GROUP BY customer_id
),
rfm_scored AS (
    SELECT *,
        YEAR(last_purchase_date)   AS recency_year,
        NTILE(4) OVER (ORDER BY last_purchase_date DESC) AS r_score,
        NTILE(4) OVER (ORDER BY frequency DESC) AS f_score,
        NTILE(4) OVER (ORDER BY monetary DESC) AS m_score
    FROM rfm_base
)
SELECT *,
    CASE
        WHEN recency_year >= 2012 AND frequency >= 15 AND monetary > 1000 THEN 'P0 - Champions'
        WHEN recency_year BETWEEN 2011 AND 2012
             AND frequency BETWEEN 10 AND 15
             AND monetary  BETWEEN 500 AND 1000 THEN 'P1 - Loyal'
        ELSE 'P2 - At Risk / Lost'
    END AS segment
FROM rfm_scored
ORDER BY monetary DESC;

-- Segment distribution summary
WITH rfm_base AS (
    SELECT
        customer_id,
        MAX(trans_date) AS last_purchase_date,
        COUNT(*) AS frequency,
        ROUND(SUM(tran_amount), 2) AS monetary
    FROM retail_master
    GROUP BY customer_id
)
SELECT
    CASE
        WHEN YEAR(last_purchase_date) >= 2012 AND frequency >= 15 AND monetary > 1000
             THEN 'P0 - Champions'
        WHEN YEAR(last_purchase_date) BETWEEN 2011 AND 2012
             AND frequency BETWEEN 10 AND 15
             AND monetary  BETWEEN 500 AND 1000
             THEN 'P1 - Loyal'
        ELSE 'P2 - At Risk / Lost'
    END AS segment,
    COUNT(*) AS customer_count,
    ROUND(AVG(monetary), 2) AS avg_monetary,
    ROUND(AVG(frequency), 2) AS avg_frequency
FROM rfm_base
GROUP BY segment
ORDER BY customer_count DESC;


-- ============================================================
-- PHASE 4: REPORTING QUERIES (Summary Tables for Excel/PPT)
-- ============================================================

-- Report 1: Monthly Sales Summary
SELECT
    month_year AS 'Month',
    COUNT(*) AS 'Transactions',
    COUNT(DISTINCT customer_id) AS 'Unique Customers',
    ROUND(SUM(tran_amount), 2) AS 'Total Revenue',
    ROUND(AVG(tran_amount), 2) AS 'Avg Transaction Value'
FROM retail_master
GROUP BY month_year
ORDER BY month_year;

-- Report 2: Yearly KPI Summary
SELECT
    trans_year AS 'Year',
    COUNT(*) AS 'Total Transactions',
    COUNT(DISTINCT customer_id) AS 'Unique Customers',
    ROUND(SUM(tran_amount), 2) AS 'Total Revenue',
    ROUND(AVG(tran_amount), 2) AS 'Avg Transaction Value',
    ROUND(MAX(tran_amount), 2) AS 'Highest Transaction'
FROM retail_master
GROUP BY trans_year
ORDER BY trans_year;

-- Report 3: Top 10 Customers
SELECT
    customer_id AS 'Customer ID',
    COUNT(*) AS 'No. of Transactions',
    ROUND(SUM(tran_amount), 2) AS 'Total Spend',
    ROUND(AVG(tran_amount), 2) AS 'Avg Spend',
    MAX(trans_date) AS 'Last Purchase Date',
    CASE WHEN response = 1 THEN 'Active' ELSE 'Churned' END AS 'Status'
FROM retail_master
GROUP BY customer_id, response
ORDER BY `Total Spend` DESC
LIMIT 10;

-- Report 4: Churn Summary
SELECT
    CASE WHEN response = 1 THEN 'Active' ELSE 'Churned' END AS 'Customer Status',
    COUNT(DISTINCT customer_id) AS 'Customer Count',
    ROUND(SUM(tran_amount), 2) AS 'Total Revenue',
    ROUND(AVG(tran_amount), 2) AS 'Avg Spend'
FROM retail_master
GROUP BY response;

-- Report 5: RFM Segment Summary (for PPT slide)
WITH rfm AS (
    SELECT
        customer_id,
        MAX(trans_date) AS last_purchase_date,
        COUNT(*) AS frequency,
        ROUND(SUM(tran_amount), 2) AS monetary
    FROM retail_master
    GROUP BY customer_id
)
SELECT
    CASE
        WHEN YEAR(last_purchase_date) >= 2012 AND frequency >= 15 AND monetary > 1000
             THEN 'P0 - Champions'
        WHEN YEAR(last_purchase_date) BETWEEN 2011 AND 2012
             AND frequency BETWEEN 10 AND 15
             AND monetary  BETWEEN 500 AND 1000
             THEN 'P1 - Loyal'
        ELSE 'P2 - At Risk / Lost'
    END AS 'Segment',
    COUNT(*) AS 'Customers',
    ROUND(SUM(monetary), 2) AS 'Total Revenue',
    ROUND(AVG(monetary), 2) AS 'Avg Revenue per Customer',
    ROUND(AVG(frequency), 1) AS 'Avg Purchase Frequency'
FROM rfm
GROUP BY `Segment`
ORDER BY `Total Revenue` DESC;

-- ============================================================
-- END OF SCRIPT
-- ============================================================