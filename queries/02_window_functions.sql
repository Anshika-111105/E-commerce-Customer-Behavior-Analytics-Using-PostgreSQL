-- Query 1: Running Revenue (Daily Cumulative Revenue)
-- Business Value: Shows sales velocity and tracking against targets.
SELECT 
    sales_date,
    daily_revenue,
    SUM(daily_revenue) OVER (ORDER BY sales_date ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total_revenue
FROM (
    SELECT 
        DATE(order_purchase_timestamp) AS sales_date,
        SUM(payment_value) AS daily_revenue
    FROM orders
    JOIN payments USING (order_id)
    WHERE order_status = 'delivered'
    GROUP BY sales_date
) daily_sales
ORDER BY sales_date;


-- Query 2: Running Customer Count (Daily Cumulative Unique Customers)
-- Business Value: Shows customer base growth trends.
WITH first_purchases AS (
    SELECT 
        customer_unique_id,
        MIN(DATE(order_purchase_timestamp)) AS first_purchase_date
    FROM customers
    JOIN orders USING (customer_id)
    GROUP BY customer_unique_id
),
daily_new_customers AS (
    SELECT 
        first_purchase_date,
        COUNT(*) AS new_customers
    FROM first_purchases
    GROUP BY first_purchase_date
)
SELECT 
    first_purchase_date,
    new_customers,
    SUM(new_customers) OVER (ORDER BY first_purchase_date ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_customer_count
FROM daily_new_customers
ORDER BY first_purchase_date;


-- Query 3: Top 3 Selling Products Per Category
-- Business Value: Merchandising insight: helps pinpoint category best-sellers.
WITH product_sales AS (
    SELECT 
        t.product_category_name_english AS category,
        oi.product_id,
        COUNT(oi.order_item_id) AS units_sold,
        DENSE_RANK() OVER (PARTITION BY t.product_category_name_english ORDER BY COUNT(oi.order_item_id) DESC) AS rank
    FROM order_items oi
    JOIN products p ON oi.product_id = p.product_id
    JOIN product_category_name_translation t ON p.product_category_name = t.product_category_name
    GROUP BY category, oi.product_id
)
SELECT 
    category,
    product_id,
    units_sold,
    rank
FROM product_sales
WHERE rank <= 3
ORDER BY category, rank;


-- Query 4: Monthly Seller Revenue Ranking
-- Business Value: Identifies peak performing sellers dynamically month-over-month.
WITH seller_monthly_rev AS (
    SELECT 
        seller_id,
        DATE_TRUNC('month', order_purchase_timestamp) AS order_month,
        SUM(price) AS monthly_revenue
    FROM order_items
    JOIN orders USING (order_id)
    WHERE order_status = 'delivered'
    GROUP BY seller_id, order_month
)
SELECT 
    order_month,
    seller_id,
    ROUND(monthly_revenue, 2) AS monthly_revenue,
    DENSE_RANK() OVER (PARTITION BY order_month ORDER BY monthly_revenue DESC) AS seller_rank
FROM seller_monthly_rev
ORDER BY order_month, seller_rank
LIMIT 100;


-- Query 5: Customer Lifetime Order Sequence Ranking
-- Business Value: Distinguishes between first-time checkouts and subsequent purchases.
SELECT 
    c.customer_unique_id,
    o.order_id,
    o.order_purchase_timestamp,
    ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS customer_order_seq
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
ORDER BY c.customer_unique_id, customer_order_seq;


-- Query 6: Previous Purchase Date and Days Elapsed
-- Business Value: Measures customer purchase frequency patterns.
SELECT 
    c.customer_unique_id,
    o.order_id,
    o.order_purchase_timestamp,
    LAG(o.order_purchase_timestamp) OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS prev_purchase_timestamp,
    ROUND(EXTRACT(epoch FROM (o.order_purchase_timestamp - LAG(o.order_purchase_timestamp) OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp))) / 86400.0, 2) AS days_since_prev_purchase
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
ORDER BY c.customer_unique_id, o.order_purchase_timestamp;


-- Query 7: Next Purchase Timestamp
-- Business Value: Used for forward predictive models on churn and repeat checkouts.
SELECT 
    c.customer_unique_id,
    o.order_id,
    o.order_purchase_timestamp,
    LEAD(o.order_purchase_timestamp) OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS next_purchase_timestamp
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
ORDER BY c.customer_unique_id, o.order_purchase_timestamp;


-- Query 8: 7-Day Moving Average of Daily Order Value
-- Business Value: Smooths out daily volatility (like weekend drops) to show trend.
WITH daily_sales AS (
    SELECT 
        DATE(order_purchase_timestamp) AS sales_date,
        SUM(price) AS revenue
    FROM orders
    JOIN order_items USING (order_id)
    WHERE order_status = 'delivered'
    GROUP BY sales_date
)
SELECT 
    sales_date,
    revenue,
    ROUND(AVG(revenue) OVER (ORDER BY sales_date ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 2) AS moving_avg_7d
FROM daily_sales
ORDER BY sales_date;


-- Query 9: Customer's First and Last Order Value
-- Business Value: Compares a customer's entry-point purchase size vs their latest order value.
WITH order_payment_totals AS (
    SELECT 
        c.customer_unique_id,
        o.order_purchase_timestamp,
        p.payment_value,
        ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp ASC) AS row_asc,
        ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp DESC) AS row_desc
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN payments p ON o.order_id = p.order_id
)
SELECT 
    customer_unique_id,
    MAX(CASE WHEN row_asc = 1 THEN payment_value END) AS first_order_value,
    MAX(CASE WHEN row_desc = 1 THEN payment_value END) AS last_order_value
FROM order_payment_totals
GROUP BY customer_unique_id
ORDER BY first_order_value DESC
LIMIT 50;


-- Query 10: Customer Segment Deciles by Spending
-- Business Value: Segments customers into deciles (1 to 10) to identify top 10% spenders.
WITH customer_total_spend AS (
    SELECT 
        c.customer_unique_id,
        SUM(p.payment_value) AS total_spend
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN payments p ON o.order_id = p.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT 
    customer_unique_id,
    ROUND(total_spend, 2) AS total_spend,
    NTILE(10) OVER (ORDER BY total_spend DESC) AS spending_decile
FROM customer_total_spend
ORDER BY total_spend DESC
LIMIT 100;
