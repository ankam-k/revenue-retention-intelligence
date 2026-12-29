# Metric Definitions and Analytical Decisions

## 1. Dataset

The project uses the Olist Brazilian E-Commerce dataset
loaded into a local SQLite database.

The initial audit contains 99,441 orders across nine tables.

## 2. Analytical population

The primary completed-order analysis includes orders where:

    order_status = 'delivered'

The initial audit identified 96,478 delivered orders,
representing approximately 97.02% of all orders.

Incomplete, canceled and unavailable orders are excluded
from primary completed-order metrics and may be analyzed
separately.

## 3. Merchandise revenue

Delivered-order merchandise revenue is defined as the
sum of order item prices associated with delivered orders.

Freight charges and payment values are analyzed separately.

This measure is an operational sales metric, not
necessarily recognized accounting revenue.

## 4. Customer identification

The customer_unique_id column will be used to identify
returning customers across orders.

The customer_id column identifies customer records and
must not be assumed to represent a persistent individual.

## 5. Average order value

Average merchandise order value is defined as:

    Delivered-order merchandise revenue
    / Number of eligible delivered orders

The calculation must occur at the order level.

## 6. Customer inactivity

Customer inactivity will be evaluated using an explicit
observation window and inactivity threshold.

A customer with insufficient follow-up time must not be
automatically classified as churned.

## 7. Data quality observations

- Tested candidate keys contained no nulls or duplicates.
- Tested child-to-parent relationships had no unmatched rows.
- Critical audited columns contained no missing values.
- No negative item prices, freight values or payments
  were observed.
- Zero freight and payment values were retained for
  further investigation.
- Review scores were within the expected range of 1–5.
- Purchase timestamps ranged from 2016-09-04 to 2018-10-17.

## 8. Important limitation

The data quality audit validates selected checks only.
It does not establish that every record or business
relationship in the dataset is error-free.

## 9. Join safety

Order items and payments can both contain multiple rows
per order.

Joining these tables directly before aggregation can
multiply records and inflate financial metrics.

Financial measures must be aggregated to a compatible
grain before combining them.

## 10. Initial grain validation

The dataset contains multiple transactional grains.

### Order items

- Orders with items: 98,666
- Total item records: 112,650
- Average item records per order: 1.14
- Maximum item records per order: 21
- Multiple-item orders: 9,803

### Payments

- Orders with payments: 99,440
- Total payment records: 103,886
- Average payment records per order: 1.04
- Maximum payment records per order: 29
- Multiple-payment orders: 2,961

### Join fan-out risk

275 orders contain multiple item and payment records.

For these orders:

- Original item rows: 623
- Original payment rows: 711
- Direct joined rows: 1,622
- Extra item representations: 999
- Extra payment representations: 911

Item and payment tables are aggregated separately
to order_id before joining to the orders table.

## 11. Initial delivered-order KPIs

All monetary values are expressed in BRL.

- Delivered orders: 96,478
- Orders with item records: 96,478
- Orders with payment records: 96,477
- Merchandise revenue: 13,221,498.11
- Freight charges: 2,198,275.64
- Recorded payment value: 15,422,461.77
- Average merchandise order value: 137.04

Merchandise revenue plus freight is 15,419,773.75 BRL.

The recorded payment value exceeds this amount by
2,688.02 BRL in aggregate.

These are initial operational metrics and do not
represent audited accounting revenue.

One delivered order has no matching payment record.
Order-level financial reconciliation is required
before explaining aggregate discrepancies.

## Financial Reconciliation and Data Quality

### Objective

Validate whether recorded payment values align with the expected financial value of delivered orders while preserving order-level analytical grain.

### Reconciliation Formula

Expected payment is calculated as:

`Merchandise value + Freight value`

Financial difference is calculated as:

`Recorded payment - Expected payment`

The comparison uses a provisional tolerance of BRL 0.01.

### Validation Results

| Metric | Result |
|---|---:|
| Delivered orders | 96,478 |
| Delivered orders missing payment records | 1 |
| Comparable delivered orders | 96,477 |
| Matched orders | 96,178 |
| Mismatched orders | 299 |
| Match rate | 99.69% |
| Mismatch rate | 0.31% |
| Overpayment records | 260 |
| Underpayment records | 39 |
| Net financial difference | BRL 2,831.48 |
| Absolute financial difference | BRL 3,233.00 |
| Maximum individual discrepancy | BRL 182.81 |

### Key Findings

- One delivered order has no corresponding payment record.
- Most comparable orders reconcile within the defined tolerance.
- Among mismatched records, 260 have higher recorded payments and 39 have lower recorded payments.
- The largest observed order-level discrepancy is BRL 182.81.
- Positive discrepancies have a combined magnitude of BRL 3,032.24, while negative discrepancies have a combined magnitude of BRL 200.76.

### Analytical Interpretation

The reconciliation indicates that most delivered orders are consistent with the current merchandise-plus-freight calculation. However, 299 records require further investigation.

These discrepancies are not automatically classified as financial losses, profits, fraud, or incorrect charges. Additional financial components or source-data limitations may explain them.

### Engineering Considerations

- Item and payment records are aggregated independently before joining to prevent join fan-out.
- Missing payment records are identified separately from financial mismatches.
- Analytical indexes support frequently used join and filtering columns.
- Financial comparisons use a provisional one-cent tolerance.
- Consistent rounding or integer-cent arithmetic should be applied across all reconciliation queries before final reporting.

### Business Implication

Financial reconciliation should be incorporated into recurring data-quality monitoring before revenue-related metrics are published. Discrepancies should be investigated separately from missing financial records.

## Monthly Revenue Intelligence

### Objective

Evaluate monthly merchandise revenue, delivered-order volume, average order value, and month-over-month changes.

### Metric Definitions

- **Merchandise Revenue:** Sum of item prices for delivered orders, excluding freight.
- **Delivered Order Volume:** Number of qualifying delivered orders with item records.
- **Average Order Value (AOV):** Merchandise revenue divided by qualifying delivered-order volume.
- **Revenue MoM Growth:** Percentage change in merchandise revenue relative to the previous calendar month.
- **Order MoM Growth:** Percentage change in delivered-order volume relative to the previous calendar month.

### SQL Techniques

- Common Table Expressions (CTEs)
- Recursive calendar generation
- Order-level aggregation
- Window functions using LAG()
- LEFT JOIN for missing calendar periods
- COALESCE() for absent qualifying observations
- NULLIF() for undefined percentage changes

### Preliminary Findings

- November 2017 recorded the highest observed monthly merchandise revenue of BRL 987,765.37.
- November 2017 also recorded the highest observed delivered-order volume of 7,289.
- Revenue increased by 52.37% and delivered-order volume increased by 62.77% compared with October 2017.
- Despite the revenue increase, AOV decreased from BRL 144.76 to BRL 135.51, indicating that the revenue increase was associated with higher order volume rather than higher average transaction value.
- August 2018 recorded a 3.12% increase in delivered-order volume but a 3.38% decrease in merchandise revenue. AOV declined from BRL 140.92 to BRL 132.04.

### Coverage and Limitations

A continuous calendar was generated from the minimum to maximum order purchase date. The first and last calendar months were labelled as partial dataset boundary months. Interior-month labels do not independently establish source completeness.

Months without qualifying delivered orders are represented as zero in the analytical output. This does not establish that the marketplace had no orders during those periods.

Percentage growth is undefined when the preceding month's value is zero.

The earliest observations have very small denominators, making their growth percentages unstable and unsuitable for ordinary business-performance comparisons.

### Business Implication

Revenue changes should be interpreted alongside order volume and average order value. Revenue growth can result from transaction volume, transaction value, or both.

Future analysis should investigate product mix, customer composition, and possible seasonal demand patterns.

## Customer Inactivity and Churn Risk

### Population
Customers with at least one delivered order.

### Customer Identity
customer_unique_id

### Observation Cutoff
Maximum purchase date across all recorded orders.

### Inactivity Days
Calendar days between the customer's latest delivered
purchase and the dataset observation cutoff.

### Customer Classification
- One-time: exactly one delivered order.
- Repeat: two or more delivered orders.

### Inactivity Segmentation
- Active: 0–30 days
- Cooling: 31–60 days
- At Risk: 61–90 days
- Highly Inactive: 91–180 days
- Long-term Inactive: more than 180 days

### Revenue Definition
Historical merchandise revenue excluding freight,
calculated at order level before customer aggregation.

### Interpretation
The segmentation represents observed inactivity at a
historical snapshot. It does not establish permanent
customer churn or predict future revenue.

### Limitations
- Inactivity thresholds are assumed business rules.
- Older customers have longer observation opportunities.
- Recent customer cohorts may be right-censored.
- No post-dataset customer behavior is available.
- Historical revenue is not future revenue at risk.