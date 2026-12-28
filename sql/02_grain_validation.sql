-- ============================================================
-- 1. Order item grain validation
-- ============================================================

SELECT
    COUNT(*) AS orders_with_items,
    SUM(item_count) AS total_item_rows,
    ROUND(AVG(item_count), 2) AS average_items_per_order,
    MAX(item_count) AS maximum_items_per_order,
    SUM(CASE WHEN item_count = 1 THEN 1 ELSE 0 END)
        AS single_item_orders,
    SUM(CASE WHEN item_count > 1 THEN 1 ELSE 0 END)
        AS multiple_item_orders
FROM (
    SELECT
        order_id,
        COUNT(*) AS item_count
    FROM order_items
    GROUP BY order_id
) AS item_summary;

-- ============================================================
-- 2. Payment grain validation
-- ============================================================

SELECT
    COUNT(*) AS orders_with_payments,
    SUM(payment_count) AS total_payment_rows,
    ROUND(AVG(payment_count), 2) AS average_payments_per_order,
    MAX(payment_count) AS maximum_payments_per_order,
    SUM(CASE WHEN payment_count = 1 THEN 1 ELSE 0 END)
        AS single_payment_orders,
    SUM(CASE WHEN payment_count > 1 THEN 1 ELSE 0 END)
        AS multiple_payment_orders
FROM (
    SELECT
        order_id,
        COUNT(*) AS payment_count
    FROM payments
    GROUP BY order_id
) AS payment_summary;

-- ============================================================
-- 3. Orders with multiple items AND multiple payments
-- ============================================================

WITH item_counts AS (
    SELECT
        order_id,
        COUNT(*) AS item_count
    FROM order_items
    GROUP BY order_id
),

payment_counts AS (
    SELECT
        order_id,
        COUNT(*) AS payment_count
    FROM payments
    GROUP BY order_id
)

SELECT
    COUNT(*) AS affected_orders,
    SUM(i.item_count) AS original_item_rows,
    SUM(p.payment_count) AS original_payment_rows,
    SUM(i.item_count * p.payment_count) AS direct_join_rows,
    SUM(i.item_count * p.payment_count - i.item_count)
        AS extra_item_rows,
    SUM(i.item_count * p.payment_count - p.payment_count)
        AS extra_payment_rows
FROM item_counts i
INNER JOIN payment_counts p
    ON i.order_id = p.order_id
WHERE i.item_count > 1
  AND p.payment_count > 1;

-- ============================================================
-- 4. Safe order-level aggregation
-- ============================================================

WITH item_totals AS (
    SELECT
        order_id,
        SUM(price) AS merchandise_value,
        SUM(freight_value) AS freight_value
    FROM order_items
    GROUP BY order_id
),

payment_totals AS (
    SELECT
        order_id,
        SUM(payment_value) AS payment_value
    FROM payments
    GROUP BY order_id
)

SELECT
    COUNT(*) AS delivered_orders,
    COUNT(i.order_id) AS orders_with_items,
    COUNT(p.order_id) AS orders_with_payments,
    SUM(COALESCE(i.merchandise_value, 0))
        AS merchandise_revenue,
    SUM(COALESCE(i.freight_value, 0))
        AS total_freight,
    SUM(COALESCE(p.payment_value, 0))
        AS recorded_payment_value,
    ROUND(
        SUM(COALESCE(i.merchandise_value, 0))
        / NULLIF(COUNT(*), 0),
        2
    ) AS average_merchandise_order_value
FROM orders o
LEFT JOIN item_totals i
    ON o.order_id = i.order_id
LEFT JOIN payment_totals p
    ON o.order_id = p.order_id
WHERE o.order_status = 'delivered';

