-- ============================================================
-- 06: CATEGORY REVENUE INTELLIGENCE
-- Revenue Retention & Customer Intelligence
--
-- Population: Delivered orders
-- Revenue: Merchandise value excluding freight
-- Currency: BRL
-- Grain: Order item aggregated to product category
-- ============================================================


-- ============================================================
-- SECTION A: CATEGORY REVENUE AND PARETO ANALYSIS
-- ============================================================

WITH delivered_items AS (

    SELECT
        oi.order_id,
        oi.product_id,
        oi.price,

        p.product_category_name AS category_code,

        ct.product_category_name_english AS category_english

    FROM order_items oi

    INNER JOIN orders o
        ON oi.order_id = o.order_id

    LEFT JOIN products p
        ON oi.product_id = p.product_id

    LEFT JOIN category_translation ct
        ON p.product_category_name =
           ct.product_category_name

    WHERE o.order_status = 'delivered'

),


category_metrics AS (

    SELECT
        category_code,

        COALESCE(
            category_english,
            category_code,
            'Unclassified'
        ) AS category_name,

        COUNT(DISTINCT order_id) AS total_orders,

        COUNT(*) AS total_items,

        COUNT(DISTINCT product_id) AS total_products,

        SUM(price) AS total_revenue

    FROM delivered_items

    GROUP BY
        category_code,
        category_english

),


revenue_totals AS (

    SELECT
        SUM(total_revenue) AS overall_revenue

    FROM category_metrics

),


ranked_categories AS (

    SELECT
        category_code,
        category_name,
        total_orders,
        total_items,
        total_products,
        total_revenue,

        ROW_NUMBER() OVER (
            ORDER BY
                total_revenue DESC,
                category_code
        ) AS revenue_rank,

        ROUND(
            100.0 * total_revenue
            / NULLIF(overall_revenue, 0),
            2
        ) AS revenue_share_pct

    FROM category_metrics

    CROSS JOIN revenue_totals

),


cumulative_analysis AS (

    SELECT
        *,

        ROUND(
            100.0 * SUM(total_revenue) OVER (
                ORDER BY revenue_rank
                ROWS BETWEEN UNBOUNDED PRECEDING
                AND CURRENT ROW
            )
            / NULLIF(
                SUM(total_revenue) OVER (),
                0
            ),
            2
        ) AS cumulative_revenue_pct

    FROM ranked_categories

)


SELECT
    revenue_rank,

    category_code,

    category_name,

    total_orders,

    total_items,

    total_products,

    ROUND(total_revenue, 2) AS revenue_brl,

    ROUND(
        total_revenue
        / NULLIF(total_orders, 0),
        2
    ) AS category_order_value_brl,

    revenue_share_pct,

    cumulative_revenue_pct,

    CASE

        WHEN cumulative_revenue_pct <= 80
            THEN 'Within first 80%'

        WHEN cumulative_revenue_pct - revenue_share_pct < 80
            THEN 'Crosses 80%'

        ELSE 'Remaining revenue'

    END AS pareto_segment

FROM cumulative_analysis

ORDER BY revenue_rank;