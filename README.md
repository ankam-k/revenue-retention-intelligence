# Revenue Retention & Customer Intelligence

An end-to-end data analytics project investigating e-commerce revenue, customer retention, purchasing behaviour, financial reconciliation, customer value and revenue anomalies.

## Project Overview

This project transforms the Brazilian Olist e-commerce dataset into a reproducible analytical pipeline using SQL, Python and SQLite.

The objective is to move beyond descriptive sales reporting and answer business questions about revenue performance, repeat purchasing, customer concentration, retention patterns and unusual revenue movements.

The project combines analytical SQL, data validation, Python-based analysis, automated testing and an interactive business intelligence dashboard.

## Tech Stack

| Category | Technology |
|---|---|
| Database | SQLite |
| Data manipulation | Python, Pandas, NumPy |
| Analytics | SQL, CTEs, Window Functions |
| Visualization | Matplotlib, Seaborn, Plotly |
| Interactive dashboard | Streamlit |
| Reporting | Jupyter Notebook, HTML |
| Testing | Pytest, Python assertions |
| Version control | Git, GitHub |

## Dataset

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

The relational dataset includes customers, orders, order items, payments, reviews, products, sellers and geographical information.

| Dataset property | Value |
|---|---:|
| Raw orders | 99,441 |
| Order items | 112,650 |
| Payment records | 103,886 |
| Raw data coverage | Sep 2016 – Oct 2018 |
| Total raw records across tables | 1,550,922 |

The original dataset uses Brazilian real (BRL).

## Analytical Pipeline

```text
Raw CSV datasets
       ↓
SQLite database ingestion
       ↓
Data quality and integrity checks
       ↓
Grain validation and fan-out prevention
       ↓
Financial reconciliation
       ↓
Revenue and category intelligence
       ↓
Customer intelligence and cohort retention
       ↓
Repeat-purchase funnel analysis
       ↓
Customer inactivity and value analysis
       ↓
Revenue anomaly detection
       ↓
Automated metric validation
       ↓
Python visualizations and EDA
       ↓
Interactive Streamlit dashboard
       ↓
Business insights and recommendations
```

## Business Questions

1. How does monthly merchandise revenue change over time?
2. Is revenue growth associated with order volume or order value?
3. How frequently do customers make repeat purchases?
4. What proportion of customers progress to a second and third purchase?
5. How concentrated is revenue among high-value customers?
6. Which months deviate from their historical revenue baseline?
7. How closely do recorded payments reconcile with order values?
8. How do customer cohorts behave over time?
9. How can customers be segmented by observed inactivity?

## Metric Definitions

| Metric | Definition |
|---|---|
| Delivered orders | Orders with delivered status |
| Merchandise revenue | Sum of item prices, excluding freight |
| Average order value | Merchandise revenue / delivered orders |
| Unique customers | Distinct customer_unique_id |
| Repeat customer | Customer with more than one delivered order |
| Cohort | First observed delivered purchase month |
| Retention | Returning customers / original cohort size |
| Inactivity | Days since last delivered purchase |
| Customer lifetime revenue | Observed merchandise revenue per customer |
| Revenue anomaly | Revenue deviation exceeding the defined baseline threshold |

## Key Analytical Findings

### 1. Revenue Performance

- 96,478 delivered orders.
- BRL 13,221,498.11 in merchandise revenue.
- BRL 137.04 overall merchandise average order value.
- November 2017 recorded the highest monthly merchandise revenue among the observed delivered-order months.

### 2. Financial Reconciliation

Among 96,477 delivered orders with comparable payment records:

| Metric | Result |
|---|---:|
| Matched orders | 96,178 |
| Mismatched orders | 299 |
| Match rate | 99.69% |
| Positive discrepancies | 260 |
| Negative discrepancies | 39 |
| Net difference | BRL 2,831.48 |
| Absolute difference | BRL 3,233.00 |

One delivered order had no corresponding payment record.

These discrepancies are investigation candidates, not confirmed financial losses or fraud.

### 3. Revenue Anomalies

Revenue anomalies are evaluated using the previous three calendar months and a ±30% deviation threshold.

| Classification | Months |
|---|---:|
| Positive anomaly | 4 |
| Negative anomaly | 0 |
| Within threshold | 14 |
| Insufficient baseline | 4 |
| No delivered orders | 2 |
| Boundary months | 2 |

Positive anomalies occurred in March, April, May and November 2017.

Order-volume deviation was the dominant observed signal in these months. This is descriptive evidence, not causal proof.

### 4. Repeat-Purchase Funnel

The repeat-purchase funnel measures how many distinct customers reached successive delivered-purchase milestones.

| Funnel Stage | Customers | Conversion from Previous Stage | Conversion from Initial Stage |
|---|---:|---:|---:|
| First delivered purchase | 93,358 | — | 100.00% |
| Second delivered purchase | 2,801 | 3.00% | 3.00% |
| Third delivered purchase | 228 | 8.14% | 0.24% |

Key observations:

- 93,358 distinct customers made at least one delivered purchase.
- 2,801 customers made at least two delivered purchases.
- 228 customers made at least three delivered purchases.
- 90,557 customers remained one-time purchasers in the observed dataset.

The funnel represents historical observed purchasing behaviour. It should not be interpreted as the probability that a newly acquired customer will return, because customers have different observation windows.

### 5. Customer Retention and Value

The project measures:

- One-time versus repeat customers.
- Monthly cohort retention.
- Customer inactivity segments.
- Lifetime merchandise revenue.
- Top 1%, 5%, 10% and 20% customer revenue concentration.
- Customer share required to reach 80% of revenue.

Future cohort periods are left unobserved rather than treated as zero retention.

## Data Quality and Engineering Decisions

- Validated primary-key uniqueness and referential integrity.
- Checked critical nulls and monetary value ranges.
- Aggregated order items and payments independently before joining to prevent fan-out.
- Distinguished merchandise revenue from freight and payments.
- Generated a complete monthly calendar.
- Preserved missing AOV for months without delivered orders.
- Used customer_unique_id for customer-level analysis.
- Treated first and last observation months cautiously.
- Created SQLite indexes for analytical queries.
- Added automated metric reconciliation checks.
- Validated repeat-purchase funnel stage consistency.

## Automated Testing

The project includes eight automated database integration tests implemented using Pytest.

| Validation | Status |
|---|---|
| Database connectivity | Passed |
| Delivered order count | Passed |
| Order ID uniqueness | Passed |
| Merchandise revenue reconciliation | Passed |
| Order-item referential integrity | Passed |
| Review-score validity | Passed |
| Repeat-purchase funnel validation | Passed |
| Repeat-purchase funnel consistency | Passed |

**Latest local execution:**

- Tests collected: 8
- Tests passed: 8
- Tests failed: 0

### Execute Tests

```bash
python -m pytest -v
```

These integration tests validate the expected analytical invariants against the locally constructed Olist database.

## Analytical Visualizations

### Monthly Merchandise Revenue

![Monthly Revenue](outputs/figures/01_monthly_revenue.png)

### Delivered Order Volume

![Order Volume](outputs/figures/02_order_volume.png)

### Average Order Value

![Average Order Value](outputs/figures/03_average_order_value.png)

### Customer Cohort Retention

![Cohort Retention](outputs/figures/04_cohort_retention.png)

### Customer Value Distribution

![Customer Value](outputs/figures/05_customer_value_distribution.png)

### Revenue Anomaly Detection

![Revenue Anomalies](outputs/figures/06_revenue_anomaly.png)

## Interactive Business Intelligence Dashboard

An interactive dashboard built using Streamlit and Plotly provides a consolidated view of the analytical results.

The dashboard contains four sections:

**1. Executive Overview**
- Total merchandise revenue.
- Delivered order count.
- Unique customers.
- Average order value.
- Monthly revenue, order volume and AOV trends.

**2. Revenue Intelligence**
- Revenue contribution by product category.
- Top-performing categories.
- Category-level performance comparisons.

**3. Customer Intelligence**
- Repeat-purchase funnel.
- Customer purchase-frequency distribution.
- Customer revenue distribution.

**4. Retention Analysis**
- Customer cohort retention heatmap.
- Customer inactivity segmentation.
- Observed customer purchasing patterns.

The dashboard also includes a date filter for exploring the selected analytical period.

### Run the Dashboard Locally

```bash
streamlit run dashboard/app.py
```

The dashboard runs locally using the SQLite database generated by the ingestion pipeline.

## Project Structure

```text
revenue-retention-intelligence/
│
├── analysis/
│   ├── validate_metrics.py
│   ├── generate_dashboard.py
│   └── executive_dashboard.py
│
├── dashboard/
│   └── app.py
│
├── data/
│   ├── raw/
│   └── processed/
│
├── database/
│   ├── load_data.py
│   ├── run_sql.py
│   └── create_indexes.py
│
├── docs/
│   ├── metric_definitions.md
│   └── revenue_anomaly_findings.md
│
├── notebooks/
│   └── 14_exploratory_data_analysis.ipynb
│
├── outputs/
│   ├── figures/
│   └── executive_dashboard.png
│
├── sql/
│   ├── 01_data_quality.sql
│   ├── 02_grain_validation.sql
│   ├── 03_financial_reconciliation.sql
│   ├── 04_revenue_intelligence.sql
│   ├── 05_revenue_coverage_diagnostics.sql
│   ├── 06_category_revenue_intelligence.sql
│   ├── 07_customer_intelligence.sql
│   ├── 08_cohort_retention.sql
│   ├── 09_churn_intelligence.sql
│   ├── 10_revenue_anomaly.sql
│   ├── 11_customer_value.sql
│   └── 12_repeat_purchase_funnel.sql
│
├── tests/
│   └── test_analytics.py
│
├── requirements.txt
├── .gitignore
└── README.md
```

## Reproducibility

### 1. Clone the Repository

```bash
git clone https://github.com/ankam-k/revenue-retention-intelligence.git
cd revenue-retention-intelligence
```

### 2. Create a Virtual Environment

Windows PowerShell:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
```

### 3. Install Dependencies

```bash
python -m pip install -r requirements.txt
```

### 4. Download the Dataset

Download the original Olist dataset and place the nine CSV files inside:

```text
data/raw/
```

Raw CSV files and the generated SQLite database are not included in the repository.

### 5. Build the Database

```bash
python database/load_data.py
python database/create_indexes.py
```

### 6. Execute Analytical SQL

Examples:

```bash
python database/run_sql.py sql/01_data_quality.sql
python database/run_sql.py sql/10_revenue_anomaly.sql
python database/run_sql.py sql/12_repeat_purchase_funnel.sql
```

### 7. Validate Metrics

```bash
python analysis/validate_metrics.py
```

### 8. Generate Visualizations

```bash
python analysis/generate_dashboard.py
python analysis/executive_dashboard.py
```

### 9. Launch the Interactive Dashboard

```bash
streamlit run dashboard/app.py
```

### 10. Execute the EDA Report

```bash
jupyter nbconvert --to html --execute notebooks/14_exploratory_data_analysis.ipynb --output 14_exploratory_data_analysis.html --output-dir outputs
```

### 11. Execute Automated Tests

```bash
python -m pytest -v
```

## Business Recommendations

- Monitor order volume and average order value separately to understand revenue movements.
- Investigate repeat-purchase barriers using review and delivery evidence.
- Examine high-value customer segments before designing retention interventions.
- Investigate unusual revenue months alongside category and operational data.
- Maintain order-level financial reconciliation controls.
- Monitor customer inactivity patterns to identify segments that may benefit from retention initiatives.

## Limitations

- Historical purchasing behaviour does not establish causality.
- Observed inactivity is not permanent customer churn.
- Revenue excludes freight and is not profit.
- Partial observation periods require cautious interpretation.
- Payment discrepancies may have legitimate explanations.
- Historical dataset patterns should not be assumed to represent current marketplace behaviour.
- Customer retention and repeat-purchase measurements are constrained by the available observation period.

## Future Improvements

- Automated scheduled data ingestion.
- Incremental data processing.
- Statistical anomaly detection alternatives.
- Delivery and review-based retention analysis.
- Expanded automated testing and analytical monitoring.

## Author

**Kavya Ankam**

Final-year B.Tech Computer Science and Engineering student.

Focus: Data Analytics, SQL, Python and Business Intelligence.

GitHub: [ankam-k](https://github.com/ankam-k)