-- ============================================================
-- MONTHLY REVENUE INTELLIGENCE
-- Population: Delivered orders with item records
-- Revenue: Merchandise value excluding freight
-- Calendar-complete monthly analysis
-- ============================================================

WITH RECURSIVE

-- 1. Generate a continuous monthly calendar

date_bounds AS (
    SELECT
        date(
            MIN(order_purchase_timestamp),
            'start of month'
        ) AS start_month,

        date(
            MAX(order_purchase_timestamp),
            'start of month'
        ) AS end_month,

        date(MIN(order_purchase_timestamp)) AS min_date,
        date(MAX(order_purchase_timestamp)) AS max_date
    FROM orders
),

calendar(order_month) AS (
    SELECT start_month
    FROM date_bounds

    UNION ALL

    SELECT date(order_month, '+1 month')
    FROM calendar, date_bounds
    WHERE order_month < end_month
),

-- 2. Aggregate item revenue at order grain

order_revenue AS (
    SELECT
        order_id,
        SUM(price) AS merchandise_revenue
    FROM order_items
    GROUP BY order_id
),

-- 3. Select qualifying delivered orders

delivered_orders AS (
    SELECT
        o.order_id,
        date(
            o.order_purchase_timestamp,
            'start of month'
        ) AS order_month,
        r.merchandise_revenue
    FROM orders o
    INNER JOIN order_revenue r
        ON o.order_id = r.order_id
    WHERE o.order_status = 'delivered'
),

-- 4. Calculate monthly business metrics

monthly_metrics AS (
    SELECT
        order_month,
        COUNT(*) AS delivered_orders,
        SUM(merchandise_revenue)
            AS merchandise_revenue
    FROM delivered_orders
    GROUP BY order_month
),

-- 5. Include missing calendar months

complete_months AS (
    SELECT
        c.order_month,

        COALESCE(m.delivered_orders, 0)
            AS delivered_orders,

        COALESCE(m.merchandise_revenue, 0)
            AS merchandise_revenue,

        CASE
            WHEN c.order_month = b.start_month
              OR c.order_month = b.end_month
            THEN 'PARTIAL'
            ELSE 'INTERIOR'
        END AS coverage_status

    FROM calendar c
    CROSS JOIN date_bounds b
    LEFT JOIN monthly_metrics m
        ON c.order_month = m.order_month
),

-- 6. Retrieve previous calendar-month metrics

growth_metrics AS (
    SELECT
        order_month,
        coverage_status,
        delivered_orders,
        merchandise_revenue,

        LAG(merchandise_revenue) OVER (
            ORDER BY order_month
        ) AS previous_revenue,

        LAG(delivered_orders) OVER (
            ORDER BY order_month
        ) AS previous_orders

    FROM complete_months
)

-- 7. Final analytical output

SELECT
    strftime('%Y-%m', order_month)
        AS order_month,

    coverage_status,

    delivered_orders,

    ROUND(merchandise_revenue, 2)
        AS merchandise_revenue,

    ROUND(
        merchandise_revenue
        / NULLIF(delivered_orders, 0),
        2
    ) AS average_order_value,

    ROUND(
        100.0
        * (merchandise_revenue - previous_revenue)
        / NULLIF(previous_revenue, 0),
        2
    ) AS revenue_mom_pct,

    ROUND(
        100.0
        * (delivered_orders - previous_orders)
        / NULLIF(previous_orders, 0),
        2
    ) AS orders_mom_pct

FROM growth_metrics
ORDER BY order_month;