-- ============================================================
-- 08: COHORT RETENTION INTELLIGENCE
-- Revenue Retention & Customer Intelligence
--
-- Population: Delivered orders
-- Customer identity: customer_unique_id
-- Cohort: Month of first observed delivered purchase
-- Activity: At least one delivered purchase in a month
-- Retention type: Calendar-month periodic retention
-- ============================================================


-- ============================================================
-- SECTION A: CUSTOMER ACQUISITION COHORTS
-- ============================================================

WITH delivered_purchases AS (

    SELECT
        c.customer_unique_id,

        o.order_id,

        date(
            o.order_purchase_timestamp,
            'start of month'
        ) AS purchase_month

    FROM orders o

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    WHERE o.order_status = 'delivered'

),


customer_cohorts AS (

    SELECT
        customer_unique_id,

        MIN(purchase_month) AS cohort_month

    FROM delivered_purchases

    GROUP BY customer_unique_id

),


cohort_sizes AS (

    SELECT
        cohort_month,

        COUNT(*) AS cohort_size

    FROM customer_cohorts

    GROUP BY cohort_month

),


dataset_bounds AS (

    SELECT
        date(
            MAX(order_purchase_timestamp),
            'start of month'
        ) AS cutoff_month

    FROM orders

)


SELECT
    cs.cohort_month,

    cs.cohort_size,

    db.cutoff_month,

    CASE
        WHEN cs.cohort_month = db.cutoff_month
            THEN 'PARTIAL'
        ELSE 'INTERIOR_OR_EARLY'
    END AS coverage_status,

    SUM(cs.cohort_size) OVER (
        ORDER BY cs.cohort_month
        ROWS BETWEEN UNBOUNDED PRECEDING
        AND CURRENT ROW
    ) AS cumulative_customers

FROM cohort_sizes cs

CROSS JOIN dataset_bounds db

ORDER BY cs.cohort_month;

-- ============================================================
-- SECTION B: MONTHLY COHORT RETENTION — LONG FORMAT
-- ============================================================

WITH RECURSIVE

dataset_bounds AS (

    SELECT
        date(
            MAX(order_purchase_timestamp),
            'start of month'
        ) AS cutoff_month

    FROM orders

),


delivered_purchases AS (

    SELECT
        c.customer_unique_id,

        o.order_id,

        date(
            o.order_purchase_timestamp,
            'start of month'
        ) AS purchase_month

    FROM orders o

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    WHERE o.order_status = 'delivered'

),


customer_cohorts AS (

    SELECT
        customer_unique_id,

        MIN(purchase_month) AS cohort_month

    FROM delivered_purchases

    GROUP BY customer_unique_id

),


cohort_sizes AS (

    SELECT
        cohort_month,

        COUNT(*) AS cohort_size

    FROM customer_cohorts

    GROUP BY cohort_month

),


customer_month_activity AS (

    SELECT DISTINCT
        cc.customer_unique_id,

        cc.cohort_month,

        dp.purchase_month

    FROM customer_cohorts cc

    INNER JOIN delivered_purchases dp
        ON cc.customer_unique_id =
           dp.customer_unique_id

),


retention_counts AS (

    SELECT
        cohort_month,

        purchase_month,

        COUNT(*) AS active_customers

    FROM customer_month_activity

    GROUP BY
        cohort_month,
        purchase_month

),


month_offsets AS (

    SELECT
        0 AS cohort_index

    UNION ALL

    SELECT
        mo.cohort_index + 1

    FROM month_offsets mo

    CROSS JOIN dataset_bounds db

    WHERE date(
        '2000-01-01',
        '+' || (mo.cohort_index + 1) || ' months'
    ) <= date(
        '2000-01-01',
        '+' || (
            12 * (
                CAST(strftime('%Y', db.cutoff_month) AS INTEGER)
                - CAST(strftime('%Y', (
                    SELECT MIN(cohort_month)
                    FROM cohort_sizes
                )) AS INTEGER)
            )
            + CAST(strftime('%m', db.cutoff_month) AS INTEGER)
            - CAST(strftime('%m', (
                SELECT MIN(cohort_month)
                FROM cohort_sizes
            )) AS INTEGER)
        ) || ' months'
    )

),


cohort_calendar AS (

    SELECT
        cs.cohort_month,

        cs.cohort_size,

        mo.cohort_index,

        date(
            cs.cohort_month,
            '+' || mo.cohort_index || ' months'
        ) AS activity_month,

        db.cutoff_month

    FROM cohort_sizes cs

    CROSS JOIN month_offsets mo

    CROSS JOIN dataset_bounds db

    WHERE date(
        cs.cohort_month,
        '+' || mo.cohort_index || ' months'
    ) <= db.cutoff_month

),


retention_metrics AS (

    SELECT
        cal.cohort_month,

        cal.cohort_size,

        cal.cohort_index,

        cal.activity_month,

        cal.cutoff_month,

        COALESCE(
            rc.active_customers,
            0
        ) AS active_customers

    FROM cohort_calendar cal

    LEFT JOIN retention_counts rc
        ON cal.cohort_month = rc.cohort_month
        AND cal.activity_month = rc.purchase_month

)


SELECT
    cohort_month,

    cohort_size,

    cohort_index,

    activity_month,

    active_customers,

    ROUND(
        100.0 * active_customers
        / NULLIF(cohort_size, 0),
        2
    ) AS retention_rate_pct,

    CASE
        WHEN activity_month = cutoff_month
            THEN 'PARTIAL'
        ELSE 'OBSERVED'
    END AS observation_status

FROM retention_metrics

ORDER BY
    cohort_month,
    cohort_index;

-- ============================================================
-- SECTION C: COHORT RETENTION MATRIX — M0 TO M12
-- ============================================================

WITH

dataset_bounds AS (

    SELECT
        date(
            MAX(order_purchase_timestamp),
            'start of month'
        ) AS cutoff_month

    FROM orders

),


delivered_purchases AS (

    SELECT
        c.customer_unique_id,

        date(
            o.order_purchase_timestamp,
            'start of month'
        ) AS purchase_month

    FROM orders o

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    WHERE o.order_status = 'delivered'

),


customer_cohorts AS (

    SELECT
        customer_unique_id,

        MIN(purchase_month) AS cohort_month

    FROM delivered_purchases

    GROUP BY customer_unique_id

),


cohort_sizes AS (

    SELECT
        cohort_month,

        COUNT(*) AS cohort_size

    FROM customer_cohorts

    GROUP BY cohort_month

),


customer_month_activity AS (

    SELECT DISTINCT
        cc.customer_unique_id,

        cc.cohort_month,

        dp.purchase_month

    FROM customer_cohorts cc

    INNER JOIN delivered_purchases dp
        ON cc.customer_unique_id =
           dp.customer_unique_id

),


indexed_activity AS (

    SELECT
        cohort_month,

        purchase_month,

        customer_unique_id,

        (
            12 * (
                CAST(strftime('%Y', purchase_month) AS INTEGER)
                - CAST(strftime('%Y', cohort_month) AS INTEGER)
            )
            + CAST(strftime('%m', purchase_month) AS INTEGER)
            - CAST(strftime('%m', cohort_month) AS INTEGER)
        ) AS cohort_index

    FROM customer_month_activity

),


retention_counts AS (

    SELECT
        cohort_month,

        cohort_index,

        COUNT(*) AS active_customers

    FROM indexed_activity

    GROUP BY
        cohort_month,
        cohort_index

),


month_offsets AS (

    SELECT 0 AS cohort_index

    UNION ALL

    SELECT cohort_index + 1

    FROM month_offsets

    WHERE cohort_index < 12

),


cohort_calendar AS (

    SELECT
        cs.cohort_month,

        cs.cohort_size,

        mo.cohort_index,

        date(
            cs.cohort_month,
            '+' || mo.cohort_index || ' months'
        ) AS activity_month,

        db.cutoff_month

    FROM cohort_sizes cs

    CROSS JOIN month_offsets mo

    CROSS JOIN dataset_bounds db

    WHERE date(
        cs.cohort_month,
        '+' || mo.cohort_index || ' months'
    ) <= db.cutoff_month

),


retention_metrics AS (

    SELECT
        cal.cohort_month,

        cal.cohort_size,

        cal.cohort_index,

        cal.activity_month,

        cal.cutoff_month,

        COALESCE(
            rc.active_customers,
            0
        ) AS active_customers,

        ROUND(
            100.0 * COALESCE(
                rc.active_customers,
                0
            ) / NULLIF(cal.cohort_size, 0),
            2
        ) AS retention_rate_pct

    FROM cohort_calendar cal

    LEFT JOIN retention_counts rc
        ON cal.cohort_month = rc.cohort_month
        AND cal.cohort_index = rc.cohort_index

)


SELECT
    cohort_month,

    cohort_size,

    MAX(CASE WHEN cohort_index = 0
        THEN retention_rate_pct END) AS m0_pct,

    MAX(CASE WHEN cohort_index = 1
        THEN retention_rate_pct END) AS m1_pct,

    MAX(CASE WHEN cohort_index = 2
        THEN retention_rate_pct END) AS m2_pct,

    MAX(CASE WHEN cohort_index = 3
        THEN retention_rate_pct END) AS m3_pct,

    MAX(CASE WHEN cohort_index = 4
        THEN retention_rate_pct END) AS m4_pct,

    MAX(CASE WHEN cohort_index = 5
        THEN retention_rate_pct END) AS m5_pct,

    MAX(CASE WHEN cohort_index = 6
        THEN retention_rate_pct END) AS m6_pct,

    MAX(CASE WHEN cohort_index = 7
        THEN retention_rate_pct END) AS m7_pct,

    MAX(CASE WHEN cohort_index = 8
        THEN retention_rate_pct END) AS m8_pct,

    MAX(CASE WHEN cohort_index = 9
        THEN retention_rate_pct END) AS m9_pct,

    MAX(CASE WHEN cohort_index = 10
        THEN retention_rate_pct END) AS m10_pct,

    MAX(CASE WHEN cohort_index = 11
        THEN retention_rate_pct END) AS m11_pct,

    MAX(CASE WHEN cohort_index = 12
        THEN retention_rate_pct END) AS m12_pct,

    MAX(cohort_index) AS max_observed_index,

    MAX(cutoff_month) AS cutoff_month

FROM retention_metrics

GROUP BY
    cohort_month,
    cohort_size

ORDER BY cohort_month;

