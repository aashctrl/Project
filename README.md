# Retail Chain Sales Analysis

> End-to-end sales data analysis project using Python, MySQL, and Excel — covering data ingestion, cleaning, exploration, RFM segmentation, churn analysis, and multi-format reporting.

---

## Project Overview

This project was completed as part of the **Internship Studio Final Project** program. The goal was to analyse retail transaction data for a chain of stores and generate meaningful business insights through structured data analysis and reporting.

**Dataset:** 125,000 transactions | 6,884 customers | 2011–2015  
**Tools Used:** Python · MySQL · Pandas · Matplotlib · Seaborn · Excel

## Project Phases

### Phase 1 — Data Collection & Database Setup
- Downloaded dataset from Kaggle (2 CSV files)
- Designed MySQL schema with 3 tables: `transactions`, `response`, `retail_master`
- Loaded data via Python connector (`mysql-connector-python`) using `executemany()` for performance
- `retail_master` includes generated columns: `trans_month`, `trans_year`, `month_year`

### Phase 2 — Data Cleaning & Preparation
- Checked for null values, duplicates, invalid amounts
- Converted `trans_date` from string (`11-Feb-13`) to MySQL `DATE` using `STR_TO_DATE()`
- Outlier detection using Z-score method (threshold: ±3 std deviations)
- Verified churn label column (`response`) for data integrity

### Phase 3 — Data Analysis
- **Basic Stats:** Total revenue ₹1.62 Cr | 2,49,938 transactions | Avg ₹64.89/transaction
- **Time Series:** Monthly revenue stable at ~₹3.5L/month (2011–2014)
- **MoM Growth:** Month-over-Month revenue change using SQL `LAG()` window function
- **Top Customers:** CS4424 leads with ₹5,866 across 78 transactions
- **Churn Analysis:** 90.6% churn rate identified — active customers spend 7% more on average
- **RFM Segmentation:** Customers classified into P0 Champions, P1 Loyal, P2 At Risk

### Phase 4 — Reporting
- Excel Dashboard with KPI cards, line chart, bar chart, pie chart, RFM chart
- 9-slide PowerPoint presentation
- 9-page Word report with tables and recommendations

---

## Key Findings

| Finding | Detail |
|---|---|
| Total Revenue | ₹1.62 Crore (2011–2015) |
| Churn Rate | **90.6%** — critically high |
| Champion Customers (P0) | 6,279 customers → 97% of revenue |
| Top Customer | CS4424 — ₹5,866 across 78 transactions |
| Active vs Churned Avg Spend | ₹69.03 vs ₹64.49 |
| Revenue Stability | ~₹3.5L/month consistently 2011–2014 |

---

## Business Recommendations

- **Loyalty Program** — Introduce rewards to reduce 90.6% churn rate
- **Re-engagement Campaigns** — Target high-value churned customers (9/10 top spenders have churned)
- **Protect P0 Champions** — 6,279 customers drive 97% of revenue; focus retention here
- **Monitor Recency** — Set automated alerts when P0 customers haven't purchased in 60+ days

---

## Database Schema

```sql
CREATE TABLE retail_master (
    customer_id   VARCHAR(10)   NOT NULL,
    trans_date    DATE          NOT NULL,
    tran_amount   DECIMAL(10,2) NOT NULL,
    response      TINYINT(1)    NOT NULL,
    total_sales   DECIMAL(10,2) GENERATED ALWAYS AS (tran_amount) STORED,
    trans_month   TINYINT       GENERATED ALWAYS AS (MONTH(trans_date)) STORED,
    trans_year    SMALLINT      GENERATED ALWAYS AS (YEAR(trans_date)) STORED,
    month_year    VARCHAR(7)    GENERATED ALWAYS AS (DATE_FORMAT(trans_date, '%Y-%m')) STORED
);
```

---

## Setup & Usage

### Prerequisites
```bash
pip install pandas mysql-connector-python matplotlib seaborn
```

### Steps
1. Clone the repository
```bash
git clone https://github.com/yourusername/retail-sales-analysis.git
```

2. Set up MySQL database — run Phase 1 section of `sql/data_cleaned.sql` in MySQL Workbench

3. Update credentials in `connector/connector.py`:
```python
conn = mysql.connector.connect(
    host="localhost",
    user="root",
    password="yourpassword",
    database="retail_db"
)
```

4. Run the connector to load data:
```bash
python connector/connector.py
```

5. Run remaining SQL phases in MySQL Workbench (`data_cleaned.sql`)

6. Open `notebooks/data_cleaning.ipynb` for Python-based analysis

---

## Excel Dashboard Preview

The Excel dashboard includes:
- **4 KPI Cards** — Total Revenue, Total Transactions, Top Customers, Churned Customers
- **Monthly Revenue Trend** — Line chart (2011–2015)
- **Top 10 Customers** — Horizontal bar chart by total spend
- **Churn Breakdown** — Pie chart (Active vs Churned)
- **RFM Segment Revenue** — Bar chart (P0 Champions vs P2 At Risk)

---

## Tech Stack

![Python](https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white)
![MySQL](https://img.shields.io/badge/MySQL-4479A1?style=for-the-badge&logo=mysql&logoColor=white)
![Pandas](https://img.shields.io/badge/Pandas-150458?style=for-the-badge&logo=pandas&logoColor=white)
![Excel](https://img.shields.io/badge/Microsoft_Excel-217346?style=for-the-badge&logo=microsoft-excel&logoColor=white)

---

## License

This project was built independently as part of my data analytics portfolio.  
Dataset sourced from [Kaggle](https://www.kaggle.com).

---

*Made by Aashi Agarwal — B.Tech CSE (Data Science), 2nd Year*
