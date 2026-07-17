-- Query 1: Customers in the Same City Buying the Same Product Category on the Same Day
-- Business Value: Uncovers local demand spikes and community purchase correlation.
SELECT 
    c1.customer_city,
    p1.product_category_name AS category,
    c1.customer_unique_id AS customer_a,
    c2.customer_unique_id AS customer_b,
    DATE(o1.order_purchase_timestamp) AS purchase_date
FROM orders o1
JOIN customers c1 ON o1.customer_id = c1.customer_id
JOIN order_items oi1 ON o1.order_id = oi1.order_id
JOIN products p1 ON oi1.product_id = p1.product_id
JOIN order_items oi2 ON oi1.product_id = oi2.product_id  -- Join on same product ID
JOIN orders o2 ON oi2.order_id = o2.order_id
JOIN customers c2 ON o2.customer_id = c2.customer_id
WHERE c1.customer_city = c2.customer_city  -- Same city
  AND c1.customer_unique_id < c2.customer_unique_id  -- Avoid duplicate combinations and matching self
  AND DATE(o1.order_purchase_timestamp) = DATE(o2.order_purchase_timestamp) -- Same day
ORDER BY purchase_date, c1.customer_city;


-- Query 2: Multiple Orders Placed on the Same Day by the Same Customer
-- Business Value: Shows repeat checkouts or split-order behaviors which drive shipping overhead.
SELECT 
    c.customer_unique_id,
    o1.order_id AS order_a_id,
    o1.order_purchase_timestamp AS order_a_time,
    o2.order_id AS order_b_id,
    o2.order_purchase_timestamp AS order_b_time,
    o2.order_purchase_timestamp - o1.order_purchase_timestamp AS time_between_orders
FROM orders o1
JOIN orders o2 ON o1.customer_id <> o2.customer_id -- Different orders
JOIN customers c ON o1.customer_id = c.customer_id
JOIN customers c2 ON o2.customer_id = c2.customer_id
WHERE c.customer_unique_id = c2.customer_unique_id -- Same customer account
  AND o1.order_id < o2.order_id -- Prevent duplicate loops
  AND DATE(o1.order_purchase_timestamp) = DATE(o2.order_purchase_timestamp) -- Same day
ORDER BY c.customer_unique_id, order_a_time;


-- Query 3: Competitor Seller Analysis (Sellers in Same City/Category Comparing Prices)
-- Business Value: Competitive intelligence: allows platform to identify high-price sellers who might need pricing guidance.
SELECT 
    s1.seller_city,
    p1.product_category_name AS category,
    s1.seller_id AS seller_a_id,
    ROUND(AVG(oi1.price), 2) AS seller_a_avg_price,
    s2.seller_id AS seller_b_id,
    ROUND(AVG(oi2.price), 2) AS seller_b_avg_price,
    ROUND(AVG(oi1.price) - AVG(oi2.price), 2) AS price_difference
FROM sellers s1
JOIN order_items oi1 ON s1.seller_id = oi1.seller_id
JOIN products p1 ON oi1.product_id = p1.product_id
JOIN sellers s2 ON s1.seller_city = s2.seller_city -- Same city
  AND s1.seller_id < s2.seller_id -- Unique pairings
JOIN order_items oi2 ON s2.seller_id = oi2.seller_id
JOIN products p2 ON oi2.product_id = p2.product_id
WHERE p1.product_category_name = p2.product_category_name -- Same category
GROUP BY s1.seller_city, category, s1.seller_id, s2.seller_id
HAVING COUNT(DISTINCT oi1.order_id) > 5 AND COUNT(DISTINCT oi2.order_id) > 5
ORDER BY price_difference DESC
LIMIT 50;


-- Query 4: Customer Order Purchase Intervals via Self Join
-- Business Value: Shows repeat purchases distribution without using window functions (SQL compatibility profile).
WITH ordered_customer_transactions AS (
    -- Assign temporary sequence row ID per customer order
    SELECT 
        c.customer_unique_id,
        o.order_id,
        o.order_purchase_timestamp AS order_time,
        ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS order_index
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
)
SELECT 
    t1.customer_unique_id,
    t1.order_id AS current_order_id,
    t1.order_time AS current_order_time,
    t2.order_id AS next_order_id,
    t2.order_time AS next_order_time,
    ROUND(EXTRACT(epoch FROM (t2.order_time - t1.order_time)) / 86400.0, 2) AS purchase_interval_days
FROM ordered_customer_transactions t1
JOIN ordered_customer_transactions t2 
  ON t1.customer_unique_id = t2.customer_unique_id 
  AND t1.order_index + 1 = t2.order_index -- Self Join on index sequence
ORDER BY t1.customer_unique_id, t1.order_time;
