-- ============================================================================
-- CASE STUDY 1: SARGability Optimization (Search Argument Able)
-- Objective: Retrieve all orders placed in October 2017.
-- ============================================================================

-- BEFORE OPTIMIZATION (Non-SARGable Query)
-- Problem: Wrapping order_purchase_timestamp in DATE_TRUNC() or EXTRACT() functions
-- prevents PostgreSQL from performing an Index Range Scan on idx_orders_purchase_timestamp.
-- The database engine must evaluate the function for every row in the table (Sequential Scan).
EXPLAIN ANALYZE
SELECT 
    order_id, 
    customer_id, 
    order_purchase_timestamp
FROM orders
WHERE EXTRACT(MONTH FROM order_purchase_timestamp) = 10 
  AND EXTRACT(YEAR FROM order_purchase_timestamp) = 2017;

-- AFTER OPTIMIZATION (SARGable Query)
-- Solution: Rewrite the condition using an explicit range comparison.
-- This allows PostgreSQL to utilize idx_orders_purchase_timestamp directly in an Index Scan.
EXPLAIN ANALYZE
SELECT 
    order_id, 
    customer_id, 
    order_purchase_timestamp
FROM orders
WHERE order_purchase_timestamp >= '2017-10-01 00:00:00' 
  AND order_purchase_timestamp < '2017-11-01 00:00:00';


-- ============================================================================
-- CASE STUDY 2: Optimizing Correlated Subqueries
-- Objective: Retrieve order details for orders with payment values higher than 
-- the average payment value of credit card payments.
-- ============================================================================

-- BEFORE OPTIMIZATION (Correlated Subquery)
-- Problem: The subquery evaluates repeatedly or prevents flat optimization.
EXPLAIN ANALYZE
SELECT 
    o.order_id,
    o.order_status,
    p.payment_value
FROM orders o
JOIN payments p ON o.order_id = p.order_id
WHERE p.payment_value > (
    SELECT AVG(p2.payment_value)
    FROM payments p2
    WHERE p2.payment_type = 'credit_card'
);

-- AFTER OPTIMIZATION (Pre-computed CTE Join)
-- Solution: Calculate the average once in a CTE and JOIN it.
-- This reduces the nested execution overhead.
EXPLAIN ANALYZE
WITH cc_average AS (
    SELECT AVG(payment_value) AS avg_value
    FROM payments
    WHERE payment_type = 'credit_card'
)
SELECT 
    o.order_id,
    o.order_status,
    p.payment_value
FROM orders o
JOIN payments p ON o.order_id = p.order_id
CROSS JOIN cc_average cca
WHERE p.payment_value > cca.avg_value;


-- ============================================================================
-- CASE STUDY 3: Join Ordering and Index Utilization on Multi-Table Joins
-- Objective: Analyze average review score per seller city for a product category.
-- ============================================================================

-- BEFORE INDEXING & TUNING
-- Note: If we run this query without the foreign key indexes (idx_order_items_product_id, 
-- idx_order_items_seller_id, idx_reviews_order_id), PostgreSQL will perform Sequential Scans 
-- on order_items and reviews, using Hash Joins which consume high temporary memory.
EXPLAIN ANALYZE
SELECT 
    s.seller_city,
    ROUND(AVG(r.review_score), 2) AS avg_review_score,
    COUNT(DISTINCT o.order_id) AS total_orders
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN sellers s ON oi.seller_id = s.seller_id
JOIN products p ON oi.product_id = p.product_id
JOIN reviews r ON o.order_id = r.order_id
WHERE p.product_category_name = 'utilidades_domesticas' -- Housewares
GROUP BY s.seller_city
ORDER BY avg_review_score DESC;

-- AFTER INDEX CREATION
-- Solution: Creating indices allows PostgreSQL to utilize B-Tree Index Scan / Bitmap Index Scan 
-- for join predicates instead of full scans.
-- (Indices created in indexes.sql: idx_order_items_product_id, idx_order_items_seller_id, idx_reviews_order_id)
-- Verify the execution plan below to witness Nested Loops or Merge Joins utilizing indexes.
EXPLAIN ANALYZE
SELECT 
    s.seller_city,
    ROUND(AVG(r.review_score), 2) AS avg_review_score,
    COUNT(DISTINCT o.order_id) AS total_orders
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN sellers s ON oi.seller_id = s.seller_id
JOIN products p ON oi.product_id = p.product_id
JOIN reviews r ON o.order_id = r.order_id
WHERE p.product_category_name = 'utilidades_domesticas'
GROUP BY s.seller_city
ORDER BY avg_review_score DESC;
