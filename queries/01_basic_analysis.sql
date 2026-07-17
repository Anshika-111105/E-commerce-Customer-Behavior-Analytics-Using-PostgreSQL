
-- Query 1: Total Revenue Generated
-- Business Value: Baseline finance health metric. Sums all successful customer payments.
SELECT 
    SUM(payment_value) AS total_revenue
FROM payments;


-- Query 2: Total Unique Customers
-- Business Value: Shows the scale of the customer acquisition base.
SELECT 
    COUNT(DISTINCT customer_unique_id) AS total_unique_customers
FROM customers;


-- Query 3: Average Order Value (AOV)
-- Business Value: Shows the average amount spent per checkout transaction.
SELECT 
    ROUND(AVG(order_total_value), 2) AS average_order_value
FROM (
    SELECT 
        order_id, 
        SUM(payment_value) AS order_total_value
    FROM payments
    GROUP BY order_id
) order_totals;


-- Query 4: Total Orders Placed per Month
-- Business Value: Helps track seasonality and transaction count volume.
SELECT 
    DATE_TRUNC('month', order_purchase_timestamp) AS order_month,
    COUNT(order_id) AS total_orders
FROM orders
GROUP BY order_month
ORDER BY order_month;


-- Query 5: Top 10 Selling Products by Volume
-- Business Value: Identifies the most popular products in terms of unit sales.
SELECT 
    product_id,
    COUNT(order_item_id) AS total_units_sold
FROM order_items
GROUP BY product_id
ORDER BY total_units_sold DESC
LIMIT 10;


-- Query 6: Top 10 Product Categories by Revenue
-- Business Value: Pinpoints the category departments generating the most revenue.
SELECT 
    t.product_category_name_english AS category_name,
    ROUND(SUM(oi.price), 2) AS total_revenue
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
JOIN product_category_name_translation t ON p.product_category_name = t.product_category_name
GROUP BY category_name
ORDER BY total_revenue DESC
LIMIT 10;


-- Query 7: Daily Sales Trend
-- Business Value: Tracks short-term revenue trends to align with daily marketing activities.
SELECT 
    DATE(order_purchase_timestamp) AS sales_date,
    ROUND(SUM(price), 2) AS daily_revenue,
    COUNT(DISTINCT order_id) AS daily_order_count
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY sales_date
ORDER BY sales_date;


-- Query 8: Monthly Sales Trend (Revenue & Order Count)
-- Business Value: Provides macro trends on sales performance.
SELECT 
    DATE_TRUNC('month', order_purchase_timestamp) AS sales_month,
    ROUND(SUM(price), 2) AS monthly_revenue,
    COUNT(DISTINCT order_id) AS monthly_order_count
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY sales_month
ORDER BY sales_month;


-- Query 9: Average Order-to-Delivery Duration (Fulfillment Latency)
-- Business Value: Operational KPI measuring logistics efficiency.
SELECT 
    ROUND(AVG(EXTRACT(epoch FROM (order_delivered_customer_date - order_purchase_timestamp)) / 86400.0), 2) AS avg_delivery_days
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL;


-- Query 10: Cancelled Orders Analysis
-- Business Value: Measures customer dissatisfaction and transaction failures.
SELECT 
    COUNT(order_id) AS cancelled_orders_count,
    ROUND(100.0 * COUNT(order_id) / (SELECT COUNT(*) FROM orders), 2) AS cancellation_rate_pct
FROM orders
WHERE order_status = 'canceled';


-- Query 11: Repeat Customers Analysis
-- Business Value: Identifies the count and order volume of customer profiles returning to buy.
SELECT 
    c.customer_unique_id,
    COUNT(o.order_id) AS orders_placed
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_unique_id
HAVING COUNT(o.order_id) > 1
ORDER BY orders_placed DESC
LIMIT 10;


-- Query 12: Inactive Customers (No orders in the last 6 months of dataset timeline)
-- Business Value: Target group list for email re-engagement campaigns.
WITH max_dataset_date AS (
    SELECT MAX(order_purchase_timestamp) AS max_date FROM orders
)
SELECT 
    c.customer_unique_id,
    MAX(o.order_purchase_timestamp) AS last_purchase_date
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
CROSS JOIN max_dataset_date m
GROUP BY c.customer_unique_id, m.max_date
HAVING MAX(o.order_purchase_timestamp) < m.max_date - INTERVAL '6 months'
ORDER BY last_purchase_date DESC
LIMIT 10;


-- Query 13: Top 10 Customer Cities by Order Volume
-- Business Value: Highlights geographical strongholds to target local marketing budgets.
SELECT 
    customer_city,
    COUNT(order_id) AS order_volume
FROM customers
JOIN orders USING (customer_id)
GROUP BY customer_city
ORDER BY order_volume DESC
LIMIT 10;


-- Query 14: Average Payment Value by Payment Type
-- Business Value: Determines preferences and average ticket sizes across payment gateways.
SELECT 
    payment_type,
    COUNT(*) AS transaction_count,
    ROUND(AVG(payment_value), 2) AS avg_payment_value
FROM payments
GROUP BY payment_type
ORDER BY avg_payment_value DESC;


-- Query 15: Revenue Contribution by Customer State
-- Business Value: Shows regional revenue concentration to focus logistics and warehouse setup.
SELECT 
    c.customer_state,
    ROUND(SUM(p.payment_value), 2) AS state_revenue,
    ROUND(100.0 * SUM(p.payment_value) / (SELECT SUM(payment_value) FROM payments), 2) AS state_revenue_pct
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN payments p ON o.order_id = p.order_id
GROUP BY c.customer_state
ORDER BY state_revenue DESC;


-- Query 16: Product Categories with Average Price Above Category Global Average
-- Business Value: Identifies premium category markets.
SELECT 
    t.product_category_name_english AS category_name,
    ROUND(AVG(oi.price), 2) AS category_avg_price
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
JOIN product_category_name_translation t ON p.product_category_name = t.product_category_name
GROUP BY category_name
HAVING AVG(oi.price) > (SELECT AVG(price) FROM order_items)
ORDER BY category_avg_price DESC;


-- Query 17: Top 10 Highest Spending Customers
-- Business Value: List of VIP customers for loyalty rewards and VIP services.
SELECT 
    c.customer_unique_id,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(p.payment_value), 2) AS total_spent
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN payments p ON o.order_id = p.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_unique_id
ORDER BY total_spent DESC
LIMIT 10;
