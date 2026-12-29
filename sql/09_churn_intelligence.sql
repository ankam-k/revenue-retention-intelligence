/*
09. Customer Churn & Inactivity Intelligence

Purpose:
- Calculate customer purchase history
- Measure inactivity at the observation cutoff
- Segment customers by inactivity risk
- Separate one-time and repeat customers
- Quantify historical merchandise revenue by segment

Population:
- Delivered orders only
- Customer identity: customer_unique_id
- Revenue: merchandise value excluding freight

Important:
Inactivity segments are analytical assumptions.
They do not confirm permanent customer churn.
*/

WITH observation_cutoff AS (

    SELECT
        MAX(DATE(order_purchase_timestamp))
            AS observation_date
    FROM orders

),

order_revenue AS (

    SELECT
        order_id,
        SUM(price) AS merchandise_revenue
    FROM order_items
    GROUP BY order_id

),

delivered_purchases AS (

    SELECT
        o.order_id,
        c.customer_unique_id,
        DATE(o.order_purchase_timestamp)
            AS purchase_date,
        r.merchandise_revenue

    FROM orders AS o

    INNER JOIN customers AS c
        ON o.customer_id = c.customer_id

    INNER JOIN order_revenue AS r
        ON o.order_id = r.order_id

    WHERE o.order_status = 'delivered'

),

customer_metrics AS (

    SELECT
        customer_unique_id,

        MIN(purchase_date)
            AS first_purchase_date,

        MAX(purchase_date)
            AS last_purchase_date,

        COUNT(DISTINCT order_id)
            AS total_orders,

        SUM(merchandise_revenue)
            AS lifetime_merchandise_revenue,

        AVG(merchandise_revenue)
            AS average_order_value

    FROM delivered_purchases

    GROUP BY customer_unique_id

),

customer_inactivity AS (

    SELECT
        c.customer_unique_id,
        c.first_purchase_date,
        c.last_purchase_date,
        c.total_orders,
        c.lifetime_merchandise_revenue,
        c.average_order_value,
        o.observation_date,

        CAST(
            julianday(o.observation_date)
            - julianday(c.last_purchase_date)
            AS INTEGER
        ) AS inactivity_days,

        CASE
            WHEN c.total_orders = 1
                THEN 'One-time'
            ELSE 'Repeat'
        END AS customer_type

    FROM customer_metrics AS c

    CROSS JOIN observation_cutoff AS o

),

segmented_customers AS (

    SELECT
        *,

        CASE
            WHEN inactivity_days <= 30
                THEN 'Active'

            WHEN inactivity_days <= 60
                THEN 'Cooling'

            WHEN inactivity_days <= 90
                THEN 'At Risk'

            WHEN inactivity_days <= 180
                THEN 'Highly Inactive'

            ELSE 'Long-term Inactive'

        END AS inactivity_segment,

        CASE
            WHEN inactivity_days <= 30 THEN 1
            WHEN inactivity_days <= 60 THEN 2
            WHEN inactivity_days <= 90 THEN 3
            WHEN inactivity_days <= 180 THEN 4
            ELSE 5
        END AS segment_order

    FROM customer_inactivity

),

segment_summary AS (

    SELECT
        inactivity_segment,
        segment_order,

        COUNT(*) AS total_customers,

        SUM(
            CASE
                WHEN customer_type = 'One-time'
                THEN 1 ELSE 0
            END
        ) AS one_time_customers,

        SUM(
            CASE
                WHEN customer_type = 'Repeat'
                THEN 1 ELSE 0
            END
        ) AS repeat_customers,

        SUM(total_orders) AS total_orders,

        SUM(lifetime_merchandise_revenue)
            AS merchandise_revenue,

        AVG(inactivity_days)
            AS average_inactivity_days,

        AVG(lifetime_merchandise_revenue)
            AS average_customer_revenue

    FROM segmented_customers

    GROUP BY
        inactivity_segment,
        segment_order

)

SELECT
    inactivity_segment,

    total_customers,

    ROUND(
        100.0 * total_customers
        / SUM(total_customers) OVER (),
        2
    ) AS customer_share_pct,

    one_time_customers,

    repeat_customers,

    ROUND(
        100.0 * repeat_customers
        / NULLIF(total_customers, 0),
        2
    ) AS repeat_customer_rate_pct,

    total_orders,

    ROUND(merchandise_revenue, 2)
        AS merchandise_revenue,

    ROUND(
        100.0 * merchandise_revenue
        / SUM(merchandise_revenue) OVER (),
        2
    ) AS revenue_share_pct,

    ROUND(average_inactivity_days, 1)
        AS average_inactivity_days,

    ROUND(average_customer_revenue, 2)
        AS average_customer_revenue

FROM segment_summary

ORDER BY segment_order;

SELECT
    COUNT(DISTINCT c.customer_unique_id)
        AS expected_unique_customers,

    COUNT(DISTINCT o.order_id)
        AS expected_delivered_orders,

    ROUND(SUM(r.merchandise_revenue), 2)
        AS expected_merchandise_revenue,

    MAX(DATE(o.order_purchase_timestamp))
        AS last_delivered_purchase

FROM orders AS o

INNER JOIN customers AS c
    ON o.customer_id = c.customer_id

INNER JOIN (

    SELECT
        order_id,
        SUM(price) AS merchandise_revenue

    FROM order_items

    GROUP BY order_id

) AS r

    ON o.order_id = r.order_id

WHERE o.order_status = 'delivered';