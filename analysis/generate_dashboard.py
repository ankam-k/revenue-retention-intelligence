from pathlib import Path
import sqlite3

import pandas as pd
import matplotlib.pyplot as plt
import seaborn as sns


# ============================================================
# 01. PROJECT CONFIGURATION
# ============================================================

ROOT = Path(__file__).resolve().parents[1]

DB_PATH = ROOT / "data" / "processed" / "olist.db"
OUTPUT = ROOT / "outputs" / "figures"

OUTPUT.mkdir(parents=True, exist_ok=True)

sns.set_theme(
    style="whitegrid",
    context="notebook"
)

plt.rcParams["figure.dpi"] = 120
plt.rcParams["savefig.dpi"] = 300

if not DB_PATH.exists():
    raise FileNotFoundError(
        f"Database not found: {DB_PATH}"
    )


# ============================================================
# 02. REUSABLE SQL QUERIES
# ============================================================

ORDER_REVENUE = """
WITH order_revenue AS (
    SELECT
        order_id,
        SUM(price) AS revenue
    FROM order_items
    GROUP BY order_id
)
"""

MONTHLY_SQL = ORDER_REVENUE + """
SELECT
    strftime('%Y-%m', o.order_purchase_timestamp) AS month,
    COUNT(*) AS orders,
    SUM(r.revenue) AS revenue,
    AVG(r.revenue) AS aov
FROM orders o
JOIN order_revenue r
    ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
GROUP BY month
ORDER BY month;
"""


COHORT_SQL = """
WITH delivered AS (
    SELECT DISTINCT
        c.customer_unique_id AS customer_id,
        date(
            o.order_purchase_timestamp,
            'start of month'
        ) AS purchase_month
    FROM orders o
    JOIN customers c
        ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
),

cohorts AS (
    SELECT
        customer_id,
        MIN(purchase_month) AS cohort_month
    FROM delivered
    GROUP BY customer_id
),

cohort_sizes AS (
    SELECT
        cohort_month,
        COUNT(*) AS cohort_size
    FROM cohorts
    GROUP BY cohort_month
),

activity AS (
    SELECT
        c.cohort_month,
        d.purchase_month,

        (
            CAST(strftime('%Y', d.purchase_month) AS INTEGER)
            -
            CAST(strftime('%Y', c.cohort_month) AS INTEGER)
        ) * 12
        +
        (
            CAST(strftime('%m', d.purchase_month) AS INTEGER)
            -
            CAST(strftime('%m', c.cohort_month) AS INTEGER)
        ) AS cohort_index,

        COUNT(DISTINCT d.customer_id) AS active_customers

    FROM delivered d
    JOIN cohorts c
        ON d.customer_id = c.customer_id

    GROUP BY
        c.cohort_month,
        d.purchase_month
)

SELECT
    a.cohort_month,
    a.cohort_index,
    s.cohort_size,
    a.active_customers,

    ROUND(
        100.0 * a.active_customers
        / s.cohort_size,
        2
    ) AS retention_pct

FROM activity a
JOIN cohort_sizes s
    ON a.cohort_month = s.cohort_month

ORDER BY
    a.cohort_month,
    a.cohort_index;
"""


CUSTOMER_VALUE_SQL = ORDER_REVENUE + """
SELECT
    c.customer_unique_id AS customer_id,
    COUNT(*) AS orders,
    SUM(r.revenue) AS lifetime_revenue

FROM orders o

JOIN customers c
    ON o.customer_id = c.customer_id

JOIN order_revenue r
    ON o.order_id = r.order_id

WHERE o.order_status = 'delivered'

GROUP BY c.customer_unique_id;
"""


# ============================================================
# 03. HELPER FUNCTIONS
# ============================================================

def save_figure(filename):
    path = OUTPUT / filename

    plt.tight_layout()

    plt.savefig(
        path,
        bbox_inches="tight"
    )

    plt.close()

    print(f"Created: {path}")


def chart_title(title, subtitle=None):
    plt.title(
        title,
        fontsize=16,
        fontweight="bold",
        pad=15
    )

    if subtitle:
        plt.suptitle(
            subtitle,
            fontsize=9,
            y=0.92
        )


def format_month_axis():
    plt.xticks(rotation=45, ha="right")

    ax = plt.gca()

    ax.yaxis.set_major_formatter(
        plt.FuncFormatter(
            lambda x, _: f"{x:,.0f}"
        )
    )


# ============================================================
# 04. LOAD ANALYTICAL DATA
# ============================================================

print("Connecting to SQLite...")

with sqlite3.connect(DB_PATH) as conn:

    monthly = pd.read_sql_query(
        MONTHLY_SQL,
        conn
    )

    cohorts = pd.read_sql_query(
        COHORT_SQL,
        conn
    )

    customers = pd.read_sql_query(
        CUSTOMER_VALUE_SQL,
        conn
    )


if monthly.empty or cohorts.empty or customers.empty:
    raise ValueError(
        "One or more analytical datasets are empty."
    )


# Create complete calendar.
# Missing delivered-order months become zero revenue/orders.

monthly["month"] = pd.to_datetime(
    monthly["month"]
)

monthly = (
    monthly
    .set_index("month")
    .asfreq("MS")
)

monthly["orders"] = (
    monthly["orders"]
    .fillna(0)
)

monthly["revenue"] = (
    monthly["revenue"]
    .fillna(0)
)

# AOV remains missing when no delivered orders exist.


# Exclude boundary months from trend comparisons.

trend = monthly.iloc[1:-1].copy()


# ============================================================
# CHART 1 — MONTHLY MERCHANDISE REVENUE
# ============================================================

print("Generating monthly revenue chart...")

plt.figure(figsize=(12, 5))

plt.plot(
    trend.index,
    trend["revenue"],
    marker="o",
    linewidth=2,
    label="Monthly revenue"
)

plt.plot(
    trend.index,
    trend["revenue"].rolling(
        3,
        min_periods=3
    ).mean(),
    linestyle="--",
    linewidth=2,
    label="3-month moving average"
)

plt.xlabel("Month")

plt.ylabel("Revenue (BRL)")

chart_title(
    "Monthly Merchandise Revenue",
    "Delivered orders | Freight excluded"
)

format_month_axis()

plt.legend()

save_figure("01_monthly_revenue.png")


# ============================================================
# CHART 2 — MONTHLY ORDER VOLUME
# ============================================================

print("Generating order volume chart...")

plt.figure(figsize=(12, 5))

plt.bar(
    trend.index,
    trend["orders"],
    width=20
)

plt.xlabel("Month")

plt.ylabel("Delivered orders")

chart_title(
    "Monthly Delivered Order Volume"
)

format_month_axis()

save_figure("02_order_volume.png")


# ============================================================
# CHART 3 — AVERAGE ORDER VALUE
# ============================================================

print("Generating average order value chart...")

plt.figure(figsize=(12, 5))

plt.plot(
    trend.index,
    trend["aov"],
    marker="o",
    linewidth=2
)

plt.axhline(
    trend["aov"].mean(),
    linestyle="--",
    linewidth=1.5,
    label="Mean monthly AOV"
)

plt.xlabel("Month")

plt.ylabel("AOV (BRL)")

chart_title(
    "Average Merchandise Order Value",
    "Revenue per delivered order"
)

plt.xticks(rotation=45, ha="right")

plt.legend()

save_figure("03_average_order_value.png")


# ============================================================
# CHART 4 — CUSTOMER COHORT RETENTION HEATMAP
# ============================================================

print("Generating cohort retention heatmap...")

cohort_matrix = cohorts.pivot(
    index="cohort_month",
    columns="cohort_index",
    values="retention_pct"
)

# Keep first 13 observable cohort months.
# Missing past activity becomes zero.
# Future months remain missing.

cohort_matrix = cohort_matrix.reindex(
    columns=range(13)
)

cutoff = monthly.index.max()

for cohort_month in cohort_matrix.index:

    cohort_date = pd.Timestamp(cohort_month)

    for index in cohort_matrix.columns:

        activity_month = (
            cohort_date
            + pd.DateOffset(months=index)
        )

        if activity_month <= cutoff:
            cohort_matrix.loc[
                cohort_month,
                index
            ] = cohort_matrix.loc[
                cohort_month,
                index
            ] if pd.notna(
                cohort_matrix.loc[
                    cohort_month,
                    index
                ]
            ) else 0


plt.figure(figsize=(14, 10))

sns.heatmap(
    cohort_matrix,
    cmap="YlGnBu",
    vmin=0,
    vmax=100,
    annot=True,
    fmt=".1f",
    linewidths=0.4,
    mask=cohort_matrix.isna(),
    cbar_kws={
        "label": "Retention (%)"
    }
)

plt.xlabel("Months since first purchase")

plt.ylabel("Customer cohort")

chart_title(
    "Customer Cohort Retention",
    "Blank cells = future/unobserved periods"
)

save_figure("04_cohort_retention.png")


# ============================================================
# CHART 5 — CUSTOMER VALUE DISTRIBUTION
# ============================================================

print("Generating customer value distribution...")

plt.figure(figsize=(10, 5))

sns.histplot(
    customers["lifetime_revenue"],
    bins=60,
    log_scale=(True, False)
)

plt.xlabel("Customer lifetime revenue (BRL)")

plt.ylabel("Customers")

chart_title(
    "Customer Lifetime Revenue Distribution",
    "Logarithmic revenue axis"
)

save_figure("05_customer_value_distribution.png")


# ============================================================
# CHART 6 — ROLLING REVENUE ANOMALY DETECTION
# ============================================================

print("Generating revenue anomaly chart...")

anomaly = monthly.copy()

# Previous three calendar months only.
# Current month must never enter its own baseline.

anomaly["baseline"] = (
    anomaly["revenue"]
    .shift(1)
    .rolling(
        window=3,
        min_periods=3
    )
    .mean()
)

anomaly["baseline_valid"] = (
    (
        anomaly["orders"]
        .shift(1)
        .rolling(
            window=3,
            min_periods=3
        )
        .min() > 0
    )
)

anomaly["deviation_pct"] = (
    (
        anomaly["revenue"]
        - anomaly["baseline"]
    )
    / anomaly["baseline"]
    * 100
)

anomaly["evaluated"] = (
    anomaly["baseline_valid"]
    & (anomaly["orders"] > 0)
)

# Exclude first and last observation months.

anomaly.iloc[
    [0, -1],
    anomaly.columns.get_loc("evaluated")
] = False

positive = (
    anomaly["evaluated"]
    & (anomaly["deviation_pct"] > 30)
)

negative = (
    anomaly["evaluated"]
    & (anomaly["deviation_pct"] < -30)
)

plt.figure(figsize=(13, 6))

plt.plot(
    anomaly.index,
    anomaly["revenue"],
    marker="o",
    label="Actual revenue"
)

plt.plot(
    anomaly.index,
    anomaly["baseline"],
    linestyle="--",
    label="Previous 3-month baseline"
)

plt.fill_between(
    anomaly.index,
    anomaly["baseline"] * 0.70,
    anomaly["baseline"] * 1.30,
    alpha=0.15,
    label="±30% threshold"
)

plt.scatter(
    anomaly.index[positive],
    anomaly.loc[positive, "revenue"],
    marker="^",
    s=110,
    color="green",
    label="Positive anomaly",
    zorder=5
)

plt.scatter(
    anomaly.index[negative],
    anomaly.loc[negative, "revenue"],
    marker="v",
    s=110,
    color="red",
    label="Negative anomaly",
    zorder=5
)

plt.xlabel("Month")

plt.ylabel("Revenue (BRL)")

chart_title(
    "Revenue Anomaly Detection",
    "Previous 3-month baseline | ±30% threshold"
)

format_month_axis()

plt.legend()

save_figure("06_revenue_anomaly.png")


# ============================================================
# 05. EXECUTION SUMMARY
# ============================================================

print("\n" + "=" * 60)

print("DASHBOARD GENERATION COMPLETE")

print("=" * 60)

print(
    f"Delivered orders: "
    f"{int(monthly['orders'].sum()):,}"
)

print(
    f"Unique customers: "
    f"{len(customers):,}"
)

print(
    f"Merchandise revenue: "
    f"BRL {monthly['revenue'].sum():,.2f}"
)

print(
    f"Positive anomalies: "
    f"{positive.sum()}"
)

print(
    f"Negative anomalies: "
    f"{negative.sum()}"
)

print(f"Figures directory: {OUTPUT}")