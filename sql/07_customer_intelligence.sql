-- ============================================================
-- 07: CUSTOMER INTELLIGENCE
-- Revenue Retention & Customer Intelligence
--
-- Population: Delivered orders
-- Customer identity: customer_unique_id
-- Revenue: Merchandise value excluding freight
-- Currency: BRL
-- ============================================================


-- ============================================================
-- SECTION A: CUSTOMER BASE AND REPEAT PURCHASE BEHAVIOR
-- ============================================================

WITH order_revenue AS (

    SELECT
        order_id,
        SUM(price) AS merchandise_revenue

    FROM order_items

    GROUP BY order_id

),


delivered_orders AS (

    SELECT
        o.order_id,
        c.customer_unique_id,
        o.order_purchase_timestamp,
        r.merchandise_revenue

    FROM orders o

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    INNER JOIN order_revenue r
        ON o.order_id = r.order_id

    WHERE o.order_status = 'delivered'

),


customer_metrics AS (

    SELECT
        customer_unique_id,

        COUNT(*) AS total_orders,

        SUM(merchandise_revenue) AS customer_revenue,

        MIN(order_purchase_timestamp) AS first_purchase,

        MAX(order_purchase_timestamp) AS last_purchase

    FROM delivered_orders

    GROUP BY customer_unique_id

)


SELECT
    COUNT(*) AS total_customers,

    SUM(total_orders) AS total_delivered_orders,

    SUM(
        CASE
            WHEN total_orders = 1 THEN 1
            ELSE 0
        END
    ) AS single_order_customers,

    SUM(
        CASE
            WHEN total_orders >= 2 THEN 1
            ELSE 0
        END
    ) AS repeat_customers,

    ROUND(
        100.0 * SUM(
            CASE
                WHEN total_orders >= 2 THEN 1
                ELSE 0
            END
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_customer_rate_pct,

    ROUND(
        1.0 * SUM(total_orders)
        / NULLIF(COUNT(*), 0),
        4
    ) AS orders_per_customer,

    ROUND(
        SUM(customer_revenue),
        2
    ) AS total_revenue_brl,

    ROUND(
        SUM(customer_revenue)
        / NULLIF(COUNT(*), 0),
        2
    ) AS revenue_per_customer_brl,

    ROUND(
        AVG(customer_revenue),
        2
    ) AS avg_observed_customer_revenue_brl,

    MIN(first_purchase) AS first_customer_purchase,

    MAX(last_purchase) AS latest_customer_purchase

FROM customer_metrics;

-- ============================================================
-- SECTION B: CUSTOMER PURCHASE FREQUENCY DISTRIBUTION
-- ============================================================

WITH delivered_orders AS (

    SELECT
        o.order_id,
        c.customer_unique_id

    FROM orders o

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    WHERE o.order_status = 'delivered'

),


customer_frequency AS (

    SELECT
        customer_unique_id,

        COUNT(*) AS purchase_count

    FROM delivered_orders

    GROUP BY customer_unique_id

),


frequency_distribution AS (

    SELECT
        purchase_count,

        COUNT(*) AS customer_count

    FROM customer_frequency

    GROUP BY purchase_count

)


SELECT
    purchase_count,

    customer_count,

    ROUND(
        100.0 * customer_count
        / NULLIF(SUM(customer_count) OVER (), 0),
        2
    ) AS customer_share_pct,

    ROUND(
        100.0 * SUM(customer_count) OVER (
            ORDER BY purchase_count
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) / NULLIF(SUM(customer_count) OVER (), 0),
        2
    ) AS cumulative_customer_pct

FROM frequency_distribution

ORDER BY purchase_count;

-- ============================================================
-- SECTION C: CUSTOMER REVENUE CONCENTRATION
-- ============================================================

WITH order_revenue AS (

    SELECT
        order_id,
        SUM(price) AS merchandise_revenue

    FROM order_items

    GROUP BY order_id

),


delivered_orders AS (

    SELECT
        o.order_id,
        c.customer_unique_id,
        r.merchandise_revenue

    FROM orders o

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    INNER JOIN order_revenue r
        ON o.order_id = r.order_id

    WHERE o.order_status = 'delivered'

),


customer_metrics AS (

    SELECT
        customer_unique_id,

        COUNT(*) AS total_orders,

        SUM(merchandise_revenue) AS customer_revenue

    FROM delivered_orders

    GROUP BY customer_unique_id

),


ranked_customers AS (

    SELECT
        customer_unique_id,
        total_orders,
        customer_revenue,

        ROW_NUMBER() OVER (
            ORDER BY
                customer_revenue DESC,
                customer_unique_id
        ) AS customer_rank,

        COUNT(*) OVER () AS total_customers,

        SUM(customer_revenue) OVER () AS total_revenue

    FROM customer_metrics

),


concentration_metrics AS (

    SELECT
        *,

        SUM(customer_revenue) OVER (
            ORDER BY customer_rank
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS cumulative_revenue,

        CEIL(
            total_customers * 0.01
        ) AS top_1pct_limit,

        CEIL(
            total_customers * 0.05
        ) AS top_5pct_limit,

        CEIL(
            total_customers * 0.10
        ) AS top_10pct_limit,

        CEIL(
            total_customers * 0.20
        ) AS top_20pct_limit

    FROM ranked_customers

)


SELECT
    MAX(total_customers) AS total_customers,

    ROUND(
        MAX(customer_revenue),
        2
    ) AS highest_customer_revenue_brl,

    MAX(total_orders) AS max_orders_per_customer,

    ROUND(
        100.0 * SUM(
            CASE
                WHEN customer_rank <= top_1pct_limit
                    THEN customer_revenue
                ELSE 0
            END
        ) / NULLIF(MAX(total_revenue), 0),
        2
    ) AS top_1pct_revenue_share,

    ROUND(
        100.0 * SUM(
            CASE
                WHEN customer_rank <= top_5pct_limit
                    THEN customer_revenue
                ELSE 0
            END
        ) / NULLIF(MAX(total_revenue), 0),
        2
    ) AS top_5pct_revenue_share,

    ROUND(
        100.0 * SUM(
            CASE
                WHEN customer_rank <= top_10pct_limit
                    THEN customer_revenue
                ELSE 0
            END
        ) / NULLIF(MAX(total_revenue), 0),
        2
    ) AS top_10pct_revenue_share,

    ROUND(
        100.0 * SUM(
            CASE
                WHEN customer_rank <= top_20pct_limit
                    THEN customer_revenue
                ELSE 0
            END
        ) / NULLIF(MAX(total_revenue), 0),
        2
    ) AS top_20pct_revenue_share,

    MIN(
        CASE
            WHEN cumulative_revenue >= total_revenue * 0.80
                THEN customer_rank
        END
    ) AS customers_needed_for_80pct_revenue,

    ROUND(
        100.0 * MIN(
            CASE
                WHEN cumulative_revenue >= total_revenue * 0.80
                    THEN customer_rank
            END
        ) / NULLIF(MAX(total_customers), 0),
        2
    ) AS customer_pct_for_80pct_revenue

FROM concentration_metrics;