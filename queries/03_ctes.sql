--- Query 1: Customer Lifetime Value (CLV) by Monthly Signup Cohort
-- Business Value: Shows how cohort spend expands or contracts over months.
WITH cohort_definition AS (
    -- Step 1: Assign each customer unique_id to a signup cohort (first order date)
    SELECT 
        c.customer_unique_id,
        DATE_TRUNC('month', MIN(o.order_purchase_timestamp)) AS cohort_month
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
),
cohort_sizes AS (
    -- Step 2: Get total customers in each cohort
    SELECT 
        cohort_month,
        COUNT(DISTINCT customer_unique_id) AS cohort_size
    FROM cohort_definition
    GROUP BY cohort_month
),
cohort_spend AS (
    -- Step 3: Track transactions and total payments per customer over time
    SELECT 
        cd.cohort_month,
        DATE_TRUNC('month', o.order_purchase_timestamp) AS spend_month,
        SUM(p.payment_value) AS monthly_spend
    FROM cohort_definition cd
    JOIN customers c ON cd.customer_unique_id = c.customer_unique_id
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN payments p ON o.order_id = p.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY cd.cohort_month, spend_month
)
-- Step 4: Combine size and spend to get average lifetime value contribution per month
SELECT 
    cs.cohort_month,
    cs.cohort_size,
    ROUND(EXTRACT(epoch FROM (spend_month - cs.cohort_month)) / 2592000.0) AS months_since_signup,
    ROUND(SUM(monthly_spend) OVER (PARTITION BY cs.cohort_month ORDER BY spend_month), 2) AS cumulative_spend,
    ROUND((SUM(monthly_spend) OVER (PARTITION BY cs.cohort_month ORDER BY spend_month)) / cs.cohort_size, 2) AS avg_clv_per_user
FROM cohort_sizes cs
JOIN cohort_spend ON cs.cohort_month = cohort_spend.cohort_month
ORDER BY cs.cohort_month, months_since_signup;


-- Query 2: Month-over-Month (MoM) Revenue Growth Rate
-- Business Value: Tracks financial momentum and alerts to sudden sales drops.
WITH monthly_revenue AS (
    SELECT 
        DATE_TRUNC('month', order_purchase_timestamp) AS order_month,
        SUM(payment_value) AS total_revenue
    FROM orders
    JOIN payments USING (order_id)
    WHERE order_status = 'delivered'
    GROUP BY order_month
),
growth_calc AS (
    SELECT 
        order_month,
        total_revenue,
        LAG(total_revenue) OVER (ORDER BY order_month) AS prev_month_revenue
    FROM monthly_revenue
)
SELECT 
    order_month,
    ROUND(total_revenue, 2) AS current_revenue,
    ROUND(prev_month_revenue, 2) AS previous_revenue,
    ROUND(100.0 * (total_revenue - prev_month_revenue) / prev_month_revenue, 2) AS mom_growth_pct
FROM growth_calc
WHERE prev_month_revenue IS NOT NULL
ORDER BY order_month;


-- Query 3: Customer Retention Rate Analysis
-- Business Value: Monitors product stickiness and cohort health.
WITH active_users_per_month AS (
    SELECT DISTINCT
        c.customer_unique_id,
        DATE_TRUNC('month', o.order_purchase_timestamp) AS active_month
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
),
retention_matrix AS (
    SELECT 
        a1.active_month AS cohort_month,
        a2.active_month AS returning_month,
        COUNT(DISTINCT a1.customer_unique_id) AS returning_customers
    FROM active_users_per_month a1
    LEFT JOIN active_users_per_month a2 ON a1.customer_unique_id = a2.customer_unique_id
        AND a2.active_month > a1.active_month
    GROUP BY cohort_month, returning_month
),
cohort_base_sizes AS (
    SELECT 
        cohort_month,
        COUNT(DISTINCT customer_unique_id) AS base_size
    FROM active_users_per_month
    GROUP BY cohort_month
)
SELECT 
    r.cohort_month,
    cb.base_size,
    r.returning_month,
    r.returning_customers,
    ROUND(100.0 * r.returning_customers / cb.base_size, 2) AS retention_rate_pct
FROM retention_matrix r
JOIN cohort_base_sizes cb ON r.cohort_month = cb.cohort_month
WHERE r.returning_month IS NOT NULL
ORDER BY r.cohort_month, r.returning_month;


-- Query 4: Average Basket Size (Items count) and Basket Value Per Order
-- Business Value: Helps track cart size optimization.
WITH order_item_counts AS (
    SELECT 
        order_id,
        COUNT(order_item_id) AS items_in_basket,
        SUM(price) AS basket_price_value
    FROM order_items
    GROUP BY order_id
)
SELECT 
    ROUND(AVG(items_in_basket), 2) AS avg_items_per_basket,
    ROUND(AVG(basket_price_value), 2) AS avg_basket_value
FROM order_item_counts;


-- Query 5: Identifying the Top 5% Spenders and Their Average Order Interval
-- Business Value: Isolates top high-frequency buyers to target for loyalty subscriptions.
WITH user_spend AS (
    SELECT 
        c.customer_unique_id,
        SUM(p.payment_value) AS total_spent,
        PERCENT_RANK() OVER (ORDER BY SUM(p.payment_value) DESC) AS spend_pct_rank
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN payments p ON o.order_id = p.order_id
    GROUP BY c.customer_unique_id
),
top_spenders AS (
    SELECT customer_unique_id, total_spent
    FROM user_spend
    WHERE spend_pct_rank <= 0.05
),
purchase_intervals AS (
    SELECT 
        c.customer_unique_id,
        o.order_purchase_timestamp,
        LAG(o.order_purchase_timestamp) OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS prev_date
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    WHERE c.customer_unique_id IN (SELECT customer_unique_id FROM top_spenders)
)
SELECT 
    ts.customer_unique_id,
    ROUND(ts.total_spent, 2) AS total_spent,
    ROUND(AVG(EXTRACT(epoch FROM (pi.order_purchase_timestamp - pi.prev_date)) / 86400.0), 2) AS avg_days_between_orders
FROM top_spenders ts
JOIN purchase_intervals pi ON ts.customer_unique_id = pi.customer_unique_id
WHERE pi.prev_date IS NOT NULL
GROUP BY ts.customer_unique_id, ts.total_spent
ORDER BY total_spent DESC;
