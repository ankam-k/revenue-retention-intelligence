-- =====================================================
-- SECTION A: TABLE INVENTORY
-- =====================================================

SELECT
    'orders' AS table_name,
    COUNT(*) AS total_rows
FROM orders

UNION ALL

SELECT 'customers', COUNT(*) FROM customers
UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL
SELECT 'payments', COUNT(*) FROM payments
UNION ALL
SELECT 'reviews', COUNT(*) FROM reviews
UNION ALL
SELECT 'products', COUNT(*) FROM products
UNION ALL
SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL
SELECT 'geolocation', COUNT(*) FROM geolocation
UNION ALL
SELECT 'category_translation', COUNT(*) FROM category_translation;

-- =====================================================
-- SECTION B: KEY UNIQUENESS
-- =====================================================

SELECT
    'orders' AS table_name,
    'order_id' AS key_column,
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS distinct_keys,
    COUNT(*) - COUNT(DISTINCT order_id) AS duplicate_or_null_excess,
    COUNT(*) - COUNT(order_id) AS null_keys
FROM orders

UNION ALL

SELECT
    'customers',
    'customer_id',
    COUNT(*),
    COUNT(DISTINCT customer_id),
    COUNT(*) - COUNT(DISTINCT customer_id),
    COUNT(*) - COUNT(customer_id)
FROM customers

UNION ALL

SELECT
    'order_items',
    'order_id + order_item_id',
    COUNT(*),
    COUNT(DISTINCT order_id || ':' || order_item_id),
    COUNT(*) - COUNT(DISTINCT order_id || ':' || order_item_id),
    SUM(CASE
        WHEN order_id IS NULL OR order_item_id IS NULL
        THEN 1 ELSE 0
    END)
FROM order_items

UNION ALL

SELECT
    'payments',
    'order_id + payment_sequential',
    COUNT(*),
    COUNT(DISTINCT order_id || ':' || payment_sequential),
    COUNT(*) - COUNT(DISTINCT order_id || ':' || payment_sequential),
    SUM(CASE
        WHEN order_id IS NULL OR payment_sequential IS NULL
        THEN 1 ELSE 0
    END)
FROM payments

UNION ALL

SELECT
    'products',
    'product_id',
    COUNT(*),
    COUNT(DISTINCT product_id),
    COUNT(*) - COUNT(DISTINCT product_id),
    COUNT(*) - COUNT(product_id)
FROM products

UNION ALL

SELECT
    'sellers',
    'seller_id',
    COUNT(*),
    COUNT(DISTINCT seller_id),
    COUNT(*) - COUNT(DISTINCT seller_id),
    COUNT(*) - COUNT(seller_id)
FROM sellers;

-- =====================================================
-- SECTION C: MISSING CRITICAL VALUES
-- =====================================================

SELECT
    'orders' AS table_name,
    'customer_id' AS column_name,
    COUNT(*) AS total_rows,
    COUNT(*) - COUNT(customer_id) AS missing_rows
FROM orders

UNION ALL

SELECT
    'orders',
    'order_purchase_timestamp',
    COUNT(*),
    COUNT(*) - COUNT(order_purchase_timestamp)
FROM orders

UNION ALL

SELECT
    'customers',
    'customer_unique_id',
    COUNT(*),
    COUNT(*) - COUNT(customer_unique_id)
FROM customers

UNION ALL

SELECT
    'order_items',
    'product_id',
    COUNT(*),
    COUNT(*) - COUNT(product_id)
FROM order_items

UNION ALL

SELECT
    'order_items',
    'seller_id',
    COUNT(*),
    COUNT(*) - COUNT(seller_id)
FROM order_items

UNION ALL

SELECT
    'order_items',
    'price',
    COUNT(*),
    COUNT(*) - COUNT(price)
FROM order_items

UNION ALL

SELECT
    'payments',
    'payment_value',
    COUNT(*),
    COUNT(*) - COUNT(payment_value)
FROM payments;

-- =====================================================
-- SECTION D: REFERENTIAL INTEGRITY
-- =====================================================

-- Orders -> Customers
SELECT
    'orders -> customers' AS relationship,
    COUNT(*) AS total_child_rows,
    SUM(
        CASE
            WHEN c.customer_id IS NULL THEN 1
            ELSE 0
        END
    ) AS unmatched_rows
FROM orders o
LEFT JOIN customers c
    ON o.customer_id = c.customer_id

UNION ALL

-- Order items -> Orders
SELECT
    'order_items -> orders',
    COUNT(*),
    SUM(CASE WHEN o.order_id IS NULL THEN 1 ELSE 0 END)
FROM order_items oi
LEFT JOIN orders o
    ON oi.order_id = o.order_id

UNION ALL

-- Order items -> Products
SELECT
    'order_items -> products',
    COUNT(*),
    SUM(CASE WHEN p.product_id IS NULL THEN 1 ELSE 0 END)
FROM order_items oi
LEFT JOIN products p
    ON oi.product_id = p.product_id

UNION ALL

-- Order items -> Sellers
SELECT
    'order_items -> sellers',
    COUNT(*),
    SUM(CASE WHEN s.seller_id IS NULL THEN 1 ELSE 0 END)
FROM order_items oi
LEFT JOIN sellers s
    ON oi.seller_id = s.seller_id

UNION ALL

-- Payments -> Orders
SELECT
    'payments -> orders',
    COUNT(*),
    SUM(CASE WHEN o.order_id IS NULL THEN 1 ELSE 0 END)
FROM payments p
LEFT JOIN orders o
    ON p.order_id = o.order_id

UNION ALL

-- Reviews -> Orders
SELECT
    'reviews -> orders',
    COUNT(*),
    SUM(CASE WHEN o.order_id IS NULL THEN 1 ELSE 0 END)
FROM reviews r
LEFT JOIN orders o
    ON r.order_id = o.order_id;

-- ============================================================
-- E1. Order status distribution
-- ============================================================

SELECT
    order_status,
    COUNT(*) AS total_orders,
    ROUND(
        COUNT(*) * 100.0 / (SELECT COUNT(*) FROM orders),
        2
    ) AS percentage
FROM orders
GROUP BY order_status
ORDER BY total_orders DESC;

-- ============================================================
-- E2. Monetary value validation
-- ============================================================

SELECT
    'order_items' AS table_name,
    'price' AS column_name,
    COUNT(*) AS total_rows,
    MIN(price) AS minimum_value,
    MAX(price) AS maximum_value,
    SUM(CASE WHEN price < 0 THEN 1 ELSE 0 END) AS negative_values,
    SUM(CASE WHEN price = 0 THEN 1 ELSE 0 END) AS zero_values
FROM order_items

UNION ALL

SELECT
    'order_items',
    'freight_value',
    COUNT(*),
    MIN(freight_value),
    MAX(freight_value),
    SUM(CASE WHEN freight_value < 0 THEN 1 ELSE 0 END),
    SUM(CASE WHEN freight_value = 0 THEN 1 ELSE 0 END)
FROM order_items

UNION ALL

SELECT
    'payments',
    'payment_value',
    COUNT(*),
    MIN(payment_value),
    MAX(payment_value),
    SUM(CASE WHEN payment_value < 0 THEN 1 ELSE 0 END),
    SUM(CASE WHEN payment_value = 0 THEN 1 ELSE 0 END)
FROM payments;

-- ============================================================
-- E3. Review score validation
-- ============================================================

SELECT
    COUNT(*) AS total_reviews,
    MIN(review_score) AS minimum_score,
    MAX(review_score) AS maximum_score,
    SUM(
        CASE
            WHEN review_score < 1 OR review_score > 5
            THEN 1 ELSE 0
        END
    ) AS invalid_scores
FROM reviews;

-- ============================================================
-- F. Dataset time coverage
-- ============================================================

SELECT
    MIN(order_purchase_timestamp) AS first_purchase,
    MAX(order_purchase_timestamp) AS last_purchase,
    COUNT(*) AS total_orders,
    COUNT(DISTINCT DATE(order_purchase_timestamp)) AS active_dates,
    COUNT(DISTINCT strftime('%Y-%m', order_purchase_timestamp))
        AS active_months
FROM orders;