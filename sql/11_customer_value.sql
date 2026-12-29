WITH order_revenue AS (
    SELECT
        order_id,
        SUM(price) AS revenue
    FROM order_items
    GROUP BY order_id
),

customer_value AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS total_orders,
        SUM(r.revenue) AS customer_revenue
    FROM orders o
    JOIN customers c
        ON o.customer_id = c.customer_id
    JOIN order_revenue r
        ON o.order_id = r.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),

ranked_customers AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            ORDER BY customer_revenue DESC,
                     customer_unique_id
        ) AS customer_rank,
        COUNT(*) OVER () AS total_customers,
        SUM(customer_revenue) OVER () AS total_revenue,
        SUM(customer_revenue) OVER (
            ORDER BY customer_revenue DESC,
                     customer_unique_id
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS cumulative_revenue
    FROM customer_value
),

concentration AS (
    SELECT
        *,
        100.0 * customer_rank / total_customers
            AS customer_pct,
        100.0 * cumulative_revenue / total_revenue
            AS cumulative_revenue_pct
    FROM ranked_customers
)

SELECT
    COUNT(*) AS total_customers,
    ROUND(MAX(total_revenue), 2) AS total_revenue,

    ROUND(AVG(customer_revenue), 2)
        AS average_customer_value,

    ROUND(MAX(customer_revenue), 2)
        AS maximum_customer_value,

    SUM(CASE WHEN total_orders > 1
        THEN 1 ELSE 0 END)
        AS repeat_customers,

    ROUND(
        100.0 * SUM(
            CASE WHEN customer_rank <=
                (total_customers + 99) / 100
            THEN customer_revenue ELSE 0 END
        ) / MAX(total_revenue), 2
    ) AS top_1_pct_revenue_share,

    ROUND(
        100.0 * SUM(
            CASE WHEN customer_rank <=
                (total_customers * 5 + 99) / 100
            THEN customer_revenue ELSE 0 END
        ) / MAX(total_revenue), 2
    ) AS top_5_pct_revenue_share,

    ROUND(
        100.0 * SUM(
            CASE WHEN customer_rank <=
                (total_customers * 10 + 99) / 100
            THEN customer_revenue ELSE 0 END
        ) / MAX(total_revenue), 2
    ) AS top_10_pct_revenue_share,

    ROUND(
        100.0 * SUM(
            CASE WHEN customer_rank <=
                (total_customers * 20 + 99) / 100
            THEN customer_revenue ELSE 0 END
        ) / MAX(total_revenue), 2
    ) AS top_20_pct_revenue_share,

    ROUND(
        100.0 * SUM(
            CASE WHEN cumulative_revenue_pct <= 80
            THEN 1 ELSE 0 END
        ) / COUNT(*), 2
    ) AS customers_within_80_pct_revenue

FROM concentration;