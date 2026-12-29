# Revenue Retention & Customer Intelligence

An end-to-end data analytics project investigating e-commerce
revenue, customer retention, purchasing behaviour, financial
reconciliation and revenue anomalies.

## Project Overview

This project transforms the Brazilian Olist e-commerce dataset
into a reproducible analytical pipeline using SQL, Python and SQLite.

The objective is to move beyond descriptive sales reporting and
answer business questions about revenue performance, repeat
purchasing, customer concentration and unusual revenue patterns.

## Tech Stack

| Category | Technology |
|---|---|
| Database | SQLite |
| Data manipulation | Python, Pandas, NumPy |
| Analytics | SQL, CTEs, Window Functions |
| Visualization | Matplotlib, Seaborn |
| Reporting | Jupyter Notebook, HTML |
| Testing | Pytest, Python assertions |
| Version control | Git, GitHub |

## Dataset

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

The relational dataset includes customers, orders, order items,
payments, reviews, products, sellers and geographical information.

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
Customer cohort and inactivity analysis
       ↓
Revenue anomaly detection
       ↓
Customer value concentration
       ↓
Automated metric validation
       ↓
Python visualizations and EDA
       ↓
Executive dashboard
```

## Business Questions

1. How does monthly merchandise revenue change over time?
2. Is revenue growth associated with order volume or order value?
3. How frequently do customers return?
4. How concentrated is revenue among high-value customers?
5. Which months deviate from their historical revenue baseline?
6. How closely do recorded payments reconcile with order values?
7. How can customers be segmented by observed inactivity?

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
| Revenue anomaly | Revenue deviation exceeding the defined baseline threshold |

## Key Analytical Findings

### 1. Revenue performance

- 96,478 delivered orders.
- BRL 13,221,498.11 in merchandise revenue.
- BRL 137.04 overall merchandise average order value.
- November 2017 recorded the highest monthly merchandise revenue
  among the observed delivered-order months.

### 2. Financial reconciliation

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

These discrepancies are investigation candidates, not confirmed
financial losses or fraud.

### 3. Revenue anomalies

Revenue anomalies are evaluated using the previous three
calendar months and a ±30% deviation threshold.

| Classification | Months |
|---|---:|
| Positive anomaly | 4 |
| Negative anomaly | 0 |
| Within threshold | 14 |
| Insufficient baseline | 4 |
| No delivered orders | 2 |
| Boundary months | 2 |

Positive anomalies occurred in March, April, May and November
2017.

Order-volume deviation was the dominant observed signal in
these months. This is descriptive evidence, not causal proof.

### 4. Customer retention and value

The project measures:

- One-time versus repeat customers.
- Monthly cohort retention.
- Customer inactivity segments.
- Lifetime merchandise revenue.
- Top 1%, 5%, 10% and 20% customer revenue concentration.
- Customer share required to reach 80% of revenue.

Future cohort periods are left unobserved rather than treated
as zero retention.

## Data Quality and Engineering Decisions

- Validated primary-key uniqueness and referential integrity.
- Checked critical nulls and monetary value ranges.
- Aggregated order items and payments independently before
  joining to prevent fan-out.
- Distinguished merchandise revenue from freight and payments.
- Generated a complete monthly calendar.
- Preserved missing AOV for months without delivered orders.
- Used customer_unique_id for customer-level analysis.
- Treated first and last observation months cautiously.
- Created SQLite indexes for analytical queries.
- Added automated metric reconciliation checks.

## Automated Testing

The project includes six automated database integration tests
implemented using Pytest.

| Validation | Status |
|---|---|
| Database connectivity | Passed |
| Delivered order count | Passed |
| Order ID uniqueness | Passed |
| Merchandise revenue reconciliation | Passed |
| Order-item referential integrity | Passed |
| Review-score validity | Passed |

**Latest local execution:**

- Tests collected: 6
- Tests passed: 6
- Tests failed: 0
- Execution time: 2.48 seconds

### Execute tests

```bash
python -m pytest -v
```

These integration tests validate the expected analytical
invariants against the locally constructed Olist database.

## Analytical Visualizations

### Monthly merchandise revenue

![Monthly Revenue](outputs/figures/01_monthly_revenue.png)

### Delivered order volume

![Order Volume](outputs/figures/02_order_volume.png)

### Average order value

![Average Order Value](outputs/figures/03_average_order_value.png)

### Customer cohort retention

![Cohort Retention](outputs/figures/04_cohort_retention.png)

### Customer value distribution

![Customer Value](outputs/figures/05_customer_value_distribution.png)

### Revenue anomaly detection

![Revenue Anomalies](outputs/figures/06_revenue_anomaly.png)

## Executive Dashboard

![Executive Dashboard](outputs/executive_dashboard.png)

## Project Structure

```text
revenue-retention-intelligence/
├── analysis/
│   ├── validate_metrics.py
│   ├── generate_dashboard.py
│   └── executive_dashboard.py
├── data/
│   ├── raw/
│   └── processed/
├── database/
│   ├── load_data.py
│   ├── run_sql.py
│   └── create_indexes.py
├── docs/
├── notebooks/
│   └── 14_exploratory_data_analysis.ipynb
├── outputs/
│   ├── figures/
│   └── executive_dashboard.png
├── sql/
├── requirements.txt
├── .gitignore
└── README.md
```

## Reproducibility

### 1. Clone the repository

```bash
git clone https://github.com/ankam-k/revenue-retention-intelligence.git
cd revenue-retention-intelligence
```

### 2. Create a virtual environment

Windows PowerShell:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
```

### 3. Install dependencies

```bash
python -m pip install -r requirements.txt
```

### 4. Download the dataset

Download the original Olist dataset and place the nine CSV
files inside:

```text
data/raw/
```

Raw CSV files and the generated SQLite database are not
included in the repository.

### 5. Build the database

```bash
python database/load_data.py
python database/create_indexes.py
```

### 6. Execute analytical SQL

Example:

```bash
python database/run_sql.py sql/01_data_quality.sql
python database/run_sql.py sql/10_revenue_anomaly.sql
```

### 7. Validate metrics

```bash
python analysis/validate_metrics.py
```

### 8. Generate visualizations

```bash
python analysis/generate_dashboard.py
python analysis/executive_dashboard.py
```

### 9. Execute the EDA report

```bash
jupyter nbconvert --to html --execute notebooks/14_exploratory_data_analysis.ipynb --output 14_exploratory_data_analysis.html --output-dir outputs
```

## Business Recommendations

- Monitor order volume and average order value separately.
- Investigate repeat-purchase barriers using review and
  delivery evidence.
- Examine high-value customer segments before designing
  retention interventions.
- Investigate unusual revenue months alongside category and
  operational data.
- Maintain order-level financial reconciliation controls.

## Limitations

- Historical purchasing behaviour does not establish causality.
- Observed inactivity is not permanent customer churn.
- Revenue excludes freight and is not profit.
- Partial observation periods require cautious interpretation.
- Payment discrepancies may have legitimate explanations.
- Historical dataset patterns should not be assumed to
  represent current marketplace behaviour.

## Future Improvements

- Automated scheduled data ingestion.
- Interactive business intelligence dashboard.
- Incremental data processing.
- Statistical anomaly detection alternatives.
- Delivery and review-based retention analysis.
- Expanded automated testing.

## Author

**Kavya Ankam**

Final-year B.Tech Computer Science and Engineering student.

Focus: Data Analytics, SQL, Python and Business Intelligence.