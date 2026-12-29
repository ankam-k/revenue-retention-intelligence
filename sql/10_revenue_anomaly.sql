/*
10. Revenue Anomaly & Performance Intelligence

Grain:
- One row per calendar month.

Revenue:
- Delivered merchandise revenue excluding freight.

Baseline:
- Previous three calendar months.
- Current month excluded.

Limitations:
- Exploratory fixed thresholds.
- Boundary months excluded.
- Missing qualifying months invalidate baseline.
*/

WITH RECURSIVE date_bounds AS (

    SELECT
        DATE(MIN(order_purchase_timestamp), 'start of month')
            AS start_month,

        DATE(MAX(order_purchase_timestamp), 'start of month')
            AS end_month

    FROM orders

),

calendar(month_start) AS (

    SELECT start_month
    FROM date_bounds

    UNION ALL

    SELECT DATE(month_start, '+1 month')
    FROM calendar
    CROSS JOIN date_bounds

    WHERE month_start < end_month

),

order_revenue AS (

    SELECT
        order_id,
        SUM(price) AS merchandise_revenue

    FROM order_items

    GROUP BY order_id

),

monthly_metrics AS (

    SELECT
        DATE(
            o.order_purchase_timestamp,
            'start of month'
        ) AS month_start,

        COUNT(*) AS total_orders,

        SUM(r.merchandise_revenue)
            AS monthly_revenue,

        AVG(r.merchandise_revenue)
            AS average_order_value

    FROM orders AS o

    INNER JOIN order_revenue AS r
        ON o.order_id = r.order_id

    WHERE o.order_status = 'delivered'

    GROUP BY month_start

),

complete_months AS (

    SELECT
        c.month_start,

        COALESCE(m.total_orders, 0)
            AS total_orders,

        COALESCE(m.monthly_revenue, 0)
            AS monthly_revenue,

        m.average_order_value,

        CASE
            WHEN c.month_start = d.start_month
              OR c.month_start = d.end_month
                THEN 'BOUNDARY'

            ELSE 'INTERIOR'
        END AS coverage_status

    FROM calendar AS c

    CROSS JOIN date_bounds AS d

    LEFT JOIN monthly_metrics AS m
        ON c.month_start = m.month_start

),

rolling_baseline AS (

    SELECT
        *,

        AVG(monthly_revenue) OVER (
            ORDER BY month_start
            ROWS BETWEEN 3 PRECEDING AND 1 PRECEDING
        ) AS baseline_revenue,

        AVG(total_orders) OVER (
            ORDER BY month_start
            ROWS BETWEEN 3 PRECEDING AND 1 PRECEDING
        ) AS baseline_orders,

        AVG(average_order_value) OVER (
            ORDER BY month_start
            ROWS BETWEEN 3 PRECEDING AND 1 PRECEDING
        ) AS baseline_aov,

        COUNT(*) OVER (
            ORDER BY month_start
            ROWS BETWEEN 3 PRECEDING AND 1 PRECEDING
        ) AS baseline_months,

        COUNT(
            CASE
                WHEN total_orders > 0
                 AND coverage_status = 'INTERIOR'
                THEN 1
            END
        ) OVER (
            ORDER BY month_start
            ROWS BETWEEN 3 PRECEDING AND 1 PRECEDING
        ) AS valid_baseline_months

    FROM complete_months

),

deviation_metrics AS (

    SELECT
        *,

        100.0 * (
            monthly_revenue - baseline_revenue
        ) / NULLIF(baseline_revenue, 0)
            AS revenue_deviation_pct,

        100.0 * (
            total_orders - baseline_orders
        ) / NULLIF(baseline_orders, 0)
            AS order_deviation_pct,

        100.0 * (
            average_order_value - baseline_aov
        ) / NULLIF(baseline_aov, 0)
            AS aov_deviation_pct

    FROM rolling_baseline

),

classified_anomalies AS (

    SELECT
        *,

        CASE
            WHEN coverage_status = 'BOUNDARY'
                THEN 'NOT EVALUATED'

            WHEN total_orders = 0
                THEN 'NO DELIVERED ORDERS'

            WHEN baseline_months < 3
              OR valid_baseline_months < 3
                THEN 'INSUFFICIENT BASELINE'

            WHEN revenue_deviation_pct > 30
                THEN 'POSITIVE ANOMALY'

            WHEN revenue_deviation_pct < -30
                THEN 'NEGATIVE ANOMALY'

            ELSE 'WITHIN THRESHOLD'

        END AS anomaly_status,

        CASE
            WHEN coverage_status <> 'INTERIOR'
              OR total_orders = 0
              OR baseline_months < 3
              OR valid_baseline_months < 3
                THEN 'NOT EVALUATED'

            WHEN revenue_deviation_pct > 30
              OR revenue_deviation_pct < -30
                THEN CASE
                    WHEN ABS(order_deviation_pct)
                         > ABS(aov_deviation_pct)
                        THEN 'ORDER VOLUME'

                    WHEN ABS(aov_deviation_pct)
                         > ABS(order_deviation_pct)
                        THEN 'AVERAGE ORDER VALUE'

                    ELSE 'MIXED / EQUAL'
                END

            ELSE 'NOT APPLICABLE'

        END AS dominant_deviation_signal

    FROM deviation_metrics

)

SELECT
    STRFTIME('%Y-%m', month_start) AS month,

    total_orders,

    ROUND(monthly_revenue, 2)
        AS monthly_revenue,

    ROUND(baseline_revenue, 2)
        AS baseline_revenue,

    ROUND(revenue_deviation_pct, 2)
        AS revenue_deviation_pct,

    ROUND(order_deviation_pct, 2)
        AS order_deviation_pct,

    ROUND(aov_deviation_pct, 2)
        AS aov_deviation_pct,

    anomaly_status,

    dominant_deviation_signal

FROM classified_anomalies

ORDER BY month_start;