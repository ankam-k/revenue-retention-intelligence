-- ============================================================
-- 1. Monthly order population by status
-- ============================================================

SELECT
    strftime(
        '%Y-%m',
        order_purchase_timestamp
    ) AS order_month,

    COUNT(*) AS total_orders,

    SUM(
        CASE
            WHEN order_status = 'delivered'
            THEN 1 ELSE 0
        END
    ) AS delivered_orders,

    SUM(
        CASE
            WHEN order_status = 'canceled'
            THEN 1 ELSE 0
        END
    ) AS canceled_orders,

    SUM(
        CASE
            WHEN order_status = 'unavailable'
            THEN 1 ELSE 0
        END
    ) AS unavailable_orders,

    SUM(
        CASE
            WHEN order_status NOT IN (
                'delivered',
                'canceled',
                'unavailable'
            )
            THEN 1 ELSE 0
        END
    ) AS other_orders

FROM orders

WHERE strftime(
    '%Y-%m',
    order_purchase_timestamp
) IN (
    '2016-09',
    '2016-10',
    '2016-11',
    '2016-12',
    '2018-08',
    '2018-09',
    '2018-10'
)

GROUP BY order_month
ORDER BY order_month;


-- ============================================================
-- 2. Latest purchase and delivery dates by status
-- ============================================================

SELECT
    order_status,

    COUNT(*) AS total_orders,

    MIN(order_purchase_timestamp)
        AS earliest_purchase,

    MAX(order_purchase_timestamp)
        AS latest_purchase,

    MAX(order_delivered_customer_date)
        AS latest_customer_delivery

FROM orders
GROUP BY order_status
ORDER BY total_orders DESC;