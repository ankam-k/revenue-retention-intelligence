from pathlib import Path
import sqlite3
import sys

ROOT = Path(__file__).resolve().parents[1]
DB_PATH = ROOT / "data" / "processed" / "olist.db"

EXPECTED_ORDERS = 96478
EXPECTED_REVENUE = 13221498.11

if not DB_PATH.exists():
    print(f"Database not found: {DB_PATH}")
    sys.exit(1)

query = """
WITH order_revenue AS (
    SELECT
        order_id,
        SUM(price) AS revenue
    FROM order_items
    GROUP BY order_id
),

delivered AS (
    SELECT
        o.order_id,
        c.customer_unique_id,
        r.revenue
    FROM orders o
    JOIN customers c
        ON o.customer_id = c.customer_id
    JOIN order_revenue r
        ON o.order_id = r.order_id
    WHERE o.order_status = 'delivered'
),

customer_metrics AS (
    SELECT
        customer_unique_id,
        COUNT(DISTINCT order_id) AS orders,
        SUM(revenue) AS revenue
    FROM delivered
    GROUP BY customer_unique_id
)

SELECT
    COUNT(*) AS customers,
    SUM(orders) AS orders,
    ROUND(SUM(revenue), 2) AS revenue,
    MIN(orders) AS minimum_orders,
    MIN(revenue) AS minimum_revenue
FROM customer_metrics;
"""

with sqlite3.connect(DB_PATH) as conn:
    result = conn.execute(query).fetchone()

customers, orders, revenue, min_orders, min_revenue = result

checks = {
    "Delivered order count": orders == EXPECTED_ORDERS,
    "Merchandise revenue": abs(revenue - EXPECTED_REVENUE) < 0.01,
    "Valid customer count": 0 < customers <= orders,
    "Minimum customer order count": min_orders >= 1,
    "Non-negative customer revenue": min_revenue >= 0,
}

print("\nDATA VALIDATION")
print("-" * 50)
print(f"Customers : {customers:,}")
print(f"Orders    : {orders:,}")
print(f"Revenue   : BRL {revenue:,.2f}")
print("-" * 50)

for name, passed in checks.items():
    print(f"[{'PASS' if passed else 'FAIL'}] {name}")

if not all(checks.values()):
    print("\nValidation failed.")
    sys.exit(1)

print("\nAll validation checks passed.")