-- ============================================================
-- 1. Delivered orders missing payment records
-- ============================================================

WITH payment_totals AS (
    SELECT
        order_id,
        SUM(payment_value) AS payment_value
    FROM payments
    GROUP BY order_id
)

SELECT
    o.order_id,
    o.order_status,
    o.order_purchase_timestamp,
    p.payment_value
FROM orders o
LEFT JOIN payment_totals p
    ON o.order_id = p.order_id
WHERE o.order_status = 'delivered'
  AND p.order_id IS NULL;

-- ============================================================
-- 2. Order-level financial reconciliation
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
),

order_financials AS (
    SELECT
        o.order_id,
        ROUND(
            i.merchandise_value + i.freight_value,
            2
        ) AS expected_payment,
        ROUND(p.payment_value, 2) AS recorded_payment
    FROM orders o
    INNER JOIN item_totals i
        ON o.order_id = i.order_id
    INNER JOIN payment_totals p
        ON o.order_id = p.order_id
    WHERE o.order_status = 'delivered'
),

reconciliation AS (
    SELECT
        order_id,
        expected_payment,
        recorded_payment,
        ROUND(
            recorded_payment - expected_payment,
            2
        ) AS difference
    FROM order_financials
)

SELECT
    COUNT(*) AS comparable_orders,
    SUM(
        CASE WHEN ABS(difference) <= 0.01
             THEN 1 ELSE 0 END
    ) AS matched_orders,
    SUM(
        CASE WHEN ABS(difference) > 0.01
             THEN 1 ELSE 0 END
    ) AS mismatched_orders,
    SUM(
        CASE WHEN difference > 0.01
             THEN 1 ELSE 0 END
    ) AS overpayment_orders,
    SUM(
        CASE WHEN difference < -0.01
             THEN 1 ELSE 0 END
    ) AS underpayment_orders,
    ROUND(SUM(difference), 2) AS net_difference,
    ROUND(SUM(ABS(difference)), 2) AS absolute_difference,
    ROUND(MAX(ABS(difference)), 2) AS maximum_difference
FROM reconciliation;

-- ============================================================
-- 3. Largest order-level financial discrepancies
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
    o.order_id,
    ROUND(i.merchandise_value, 2) AS merchandise_value,
    ROUND(i.freight_value, 2) AS freight_value,
    ROUND(
        i.merchandise_value + i.freight_value,
        2
    ) AS expected_payment,
    ROUND(p.payment_value, 2) AS recorded_payment,
    ROUND(
        p.payment_value
        - i.merchandise_value
        - i.freight_value,
        2
    ) AS difference
FROM orders o
INNER JOIN item_totals i
    ON o.order_id = i.order_id
INNER JOIN payment_totals p
    ON o.order_id = p.order_id
WHERE o.order_status = 'delivered'
  AND ABS(
      p.payment_value
      - i.merchandise_value
      - i.freight_value
  ) > 0.01
ORDER BY ABS(difference) DESC
LIMIT 10;

