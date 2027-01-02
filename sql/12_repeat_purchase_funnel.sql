-- ============================================================
-- 12: REPEAT PURCHASE FUNNEL
-- Revenue & Retention Intelligence
--
-- Population: Customers with delivered orders
-- Customer identity: customer_unique_id
-- Funnel stages: 1+, 2+, and 3+ delivered purchases
-- ============================================================

WITH delivered_orders AS (

    SELECT DISTINCT
        o.order_id,
        c.customer_unique_id

    FROM orders AS o

    INNER JOIN customers AS c
        ON o.customer_id = c.customer_id

    WHERE o.order_status = 'delivered'

),

customer_purchase_frequency AS (

    SELECT
        customer_unique_id,
        COUNT(DISTINCT order_id) AS total_orders

    FROM delivered_orders

    GROUP BY customer_unique_id

),

funnel_counts AS (

    SELECT
        COUNT(*) AS first_purchase_customers,

        SUM(
            CASE WHEN total_orders >= 2
                THEN 1 ELSE 0
            END
        ) AS second_purchase_customers,

        SUM(
            CASE WHEN total_orders >= 3
                THEN 1 ELSE 0
            END
        ) AS third_purchase_customers

    FROM customer_purchase_frequency

),

funnel_stages AS (

    SELECT
        1 AS stage_order,
        'First delivered purchase' AS funnel_stage,
        first_purchase_customers AS customer_count

    FROM funnel_counts

    UNION ALL

    SELECT
        2,
        'Second delivered purchase',
        second_purchase_customers

    FROM funnel_counts

    UNION ALL

    SELECT
        3,
        'Third delivered purchase',
        third_purchase_customers

    FROM funnel_counts

),

funnel_metrics AS (

    SELECT
        stage_order,
        funnel_stage,
        customer_count,

        LAG(customer_count) OVER (
            ORDER BY stage_order
        ) AS previous_stage_customers,

        FIRST_VALUE(customer_count) OVER (
            ORDER BY stage_order
        ) AS initial_customers

    FROM funnel_stages

)

SELECT
    stage_order,
    funnel_stage,
    customer_count,

    ROUND(
        100.0 * customer_count
        / NULLIF(previous_stage_customers, 0),
        2
    ) AS conversion_from_previous_stage_pct,

    ROUND(
        100.0 * customer_count
        / NULLIF(initial_customers, 0),
        2
    ) AS conversion_from_first_stage_pct,

    previous_stage_customers - customer_count
        AS customers_not_progressing_from_previous_stage

FROM funnel_metrics

ORDER BY stage_order;
