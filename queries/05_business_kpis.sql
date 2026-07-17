-- Query 1: Year-over-Year (YoY) Revenue Growth
-- Business Value: Shows long-term macro corporate trajectory.
WITH yearly_sales AS (
    SELECT 
        EXTRACT(YEAR FROM order_purchase_timestamp) AS sales_year,
        SUM(payment_value) AS total_revenue
    FROM orders
    JOIN payments USING (order_id)
    WHERE order_status = 'delivered'
    GROUP BY sales_year
)
SELECT 
    sales_year,
    ROUND(total_revenue, 2) AS current_year_revenue,
    ROUND(LAG(total_revenue) OVER (ORDER BY sales_year), 2) AS previous_year_revenue,
    ROUND(100.0 * (total_revenue - LAG(total_revenue) OVER (ORDER BY sales_year)) / LAG(total_revenue) OVER (ORDER BY sales_year), 2) AS yoy_growth_pct
FROM yearly_sales
ORDER BY sales_year;


-- Query 2: Monthly Cohort Retention Grid
-- Business Value: Pivot grid layout tracking monthly survival rates of customer signups.
WITH user_first_order AS (
    SELECT 
        c.customer_unique_id,
        DATE_TRUNC('month', MIN(o.order_purchase_timestamp)) AS cohort_month
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
),
purchase_activities AS (
    SELECT DISTINCT
        ufo.customer_unique_id,
        ufo.cohort_month,
        DATE_TRUNC('month', o.order_purchase_timestamp) AS purchase_month
    FROM user_first_order ufo
    JOIN customers c ON ufo.customer_unique_id = c.customer_unique_id
    JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
),
cohort_sizes AS (
    SELECT 
        cohort_month,
        COUNT(DISTINCT customer_unique_id) AS base_cohort_size
    FROM user_first_order
    GROUP BY cohort_month
)
SELECT 
    pa.cohort_month,
    cs.base_cohort_size,
    ROUND(EXTRACT(epoch FROM (pa.purchase_month - pa.cohort_month)) / 2592000.0) AS months_since_signup,
    COUNT(DISTINCT pa.customer_unique_id) AS active_users,
    ROUND(100.0 * COUNT(DISTINCT pa.customer_unique_id) / cs.base_cohort_size, 2) AS retention_pct
FROM purchase_activities pa
JOIN cohort_sizes cs ON pa.cohort_month = cs.cohort_month
GROUP BY pa.cohort_month, cs.base_cohort_size, months_since_signup
ORDER BY pa.cohort_month, months_since_signup;


-- Query 3: Monthly Customer Churn Rate
-- Business Value: Alerts the business of customer attrition acceleration.
WITH user_activity AS (
    SELECT DISTINCT
        c.customer_unique_id,
        DATE_TRUNC('month', o.order_purchase_timestamp) AS order_month
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
),
month_boundaries AS (
    SELECT DISTINCT order_month FROM user_activity
),
churn_flags AS (
    SELECT 
        ua.order_month,
        ua.customer_unique_id,
        -- Check if the user is active next month
        CASE 
            WHEN EXISTS (
                SELECT 1 
                FROM user_activity ua_next 
                WHERE ua_next.customer_unique_id = ua.customer_unique_id 
                  AND ua_next.order_month = ua.order_month + INTERVAL '1 month'
            ) THEN 0
            ELSE 1
        END AS is_churned
    FROM user_activity ua
)
SELECT 
    order_month,
    COUNT(DISTINCT customer_unique_id) AS active_users,
    SUM(is_churned) AS churned_users,
    ROUND(100.0 * SUM(is_churned) / COUNT(DISTINCT customer_unique_id), 2) AS churn_rate_pct
FROM churn_flags
GROUP BY order_month
ORDER BY order_month;


-- Query 4: Repeat Purchase Rate (RPR)
-- Business Value: Overall health indicator of loyalty programs.
WITH customer_order_counts AS (
    SELECT 
        c.customer_unique_id,
        COUNT(o.order_id) AS order_count
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT 
    COUNT(CASE WHEN order_count > 1 THEN 1 END) AS repeat_buyers,
    COUNT(*) AS total_buyers,
    ROUND(100.0 * COUNT(CASE WHEN order_count > 1 THEN 1 END) / COUNT(*), 2) AS repeat_purchase_rate_pct
FROM customer_order_counts;


-- Query 5: Average Order Frequency (Days Between Purchases)
-- Business Value: Quantifies average purchase cycle durations.
WITH order_timestamps AS (
    SELECT 
        c.customer_unique_id,
        o.order_purchase_timestamp,
        LAG(o.order_purchase_timestamp) OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS prev_timestamp
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
)
SELECT 
    ROUND(AVG(EXTRACT(epoch FROM (order_purchase_timestamp - prev_timestamp)) / 86400.0), 2) AS avg_days_between_orders
FROM order_timestamps
WHERE prev_timestamp IS NOT NULL;


-- Query 6: Average Basket Value (ABV) vs Average Order Value (AOV)
-- Business Value: Measures difference between total order payment value and actual catalog cost of items sold.
SELECT 
    ROUND(AVG(item_value_sum), 2) AS average_basket_value,
    ROUND(AVG(payment_value_sum), 2) AS average_order_value
FROM (
    SELECT 
        o.order_id,
        COALESCE(SUM(oi.price), 0) AS item_value_sum,
        COALESCE(SUM(p.payment_value), 0) AS payment_value_sum
    FROM orders o
    LEFT JOIN order_items oi ON o.order_id = oi.order_id
    LEFT JOIN payments p ON o.order_id = p.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY o.order_id
) order_aggregations;


-- Query 7: Top Profitable/Revenue-Generating Categories
-- Business Value: Helps focus sourcing and inventory budgets.
SELECT 
    t.product_category_name_english AS category,
    ROUND(SUM(oi.price), 2) AS category_revenue
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
JOIN product_category_name_translation t ON p.product_category_name = t.product_category_name
GROUP BY category
ORDER BY category_revenue DESC
LIMIT 10;


-- Query 8: Fastest Delivery Sellers (Min 10 orders)
-- Business Value: Partner monitoring: identifies top-tier logistics sellers.
SELECT 
    oi.seller_id,
    s.seller_city,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    ROUND(AVG(EXTRACT(epoch FROM (o.order_delivered_customer_date - o.order_purchase_timestamp)) / 86400.0), 2) AS avg_delivery_days
FROM order_items oi
JOIN orders o ON oi.order_id = o.order_id
JOIN sellers s ON oi.seller_id = s.seller_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY oi.seller_id, s.seller_city
HAVING COUNT(DISTINCT oi.order_id) >= 10
ORDER BY avg_delivery_days ASC
LIMIT 10;


-- Query 9: Lowest-Rated Sellers (Min 5 reviews)
-- Business Value: Risk mitigation: flags bad actors causing negative review feedback.
SELECT 
    oi.seller_id,
    COUNT(r.review_id) AS review_count,
    ROUND(AVG(r.review_score), 2) AS avg_review_score
FROM order_items oi
JOIN reviews r ON oi.order_id = r.order_id
GROUP BY oi.seller_id
HAVING COUNT(r.review_id) >= 5
ORDER BY avg_review_score ASC
LIMIT 10;


-- Query 10: Highest-Rated Products (Min 10 reviews)
-- Business Value: Merchandising: products suitable for homepage banners and promotions.
SELECT 
    oi.product_id,
    t.product_category_name_english AS category,
    COUNT(r.review_id) AS review_count,
    ROUND(AVG(r.review_score), 2) AS avg_review_score
FROM order_items oi
JOIN reviews r ON oi.order_id = r.order_id
JOIN products p ON oi.product_id = p.product_id
JOIN product_category_name_translation t ON p.product_category_name = t.product_category_name
GROUP BY oi.product_id, category
HAVING COUNT(r.review_id) >= 10
ORDER BY avg_review_score DESC, review_count DESC
LIMIT 10;


-- Query 11: Product Category Percentage Contribution to Total Revenue
-- Business Value: Isolates top categories that "carry" the marketplace.
SELECT 
    t.product_category_name_english AS category,
    ROUND(SUM(oi.price), 2) AS category_revenue,
    ROUND(100.0 * SUM(oi.price) / (SELECT SUM(price) FROM order_items), 2) AS revenue_share_pct
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
JOIN product_category_name_translation t ON p.product_category_name = t.product_category_name
GROUP BY category
ORDER BY category_revenue DESC;


-- Query 12: Pareto (80/20) Analysis on Product Categories
-- Business Value: Demonstrates that a minority of categories provide the majority of revenue.
WITH category_sales AS (
    SELECT 
        t.product_category_name_english AS category,
        SUM(oi.price) AS revenue
    FROM order_items oi
    JOIN products p ON oi.product_id = p.product_id
    JOIN product_category_name_translation t ON p.product_category_name = t.product_category_name
    GROUP BY category
),
cumulative_shares AS (
    SELECT 
        category,
        revenue,
        SUM(revenue) OVER (ORDER BY revenue DESC ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_revenue,
        SUM(revenue) OVER () AS total_revenue
    FROM category_sales
)
SELECT 
    category,
    ROUND(revenue, 2) AS revenue,
    ROUND(100.0 * cumulative_revenue / total_revenue, 2) AS cumulative_share_pct,
    CASE 
        WHEN (cumulative_revenue / total_revenue) <= 0.80 THEN 'Pareto Core (Top 80%)'
        ELSE 'Long Tail (Bottom 20%)'
    END AS pareto_classification
FROM cumulative_shares
ORDER BY revenue DESC;


-- Query 13: ABC Analysis on Products
-- Business Value: Standard inventory classification (A: top 70% revenue, B: next 20%, C: bottom 10%).
WITH product_revenue AS (
    SELECT 
        product_id,
        SUM(price) AS revenue
    FROM order_items
    GROUP BY product_id
),
cumulative_revenue AS (
    SELECT 
        product_id,
        revenue,
        SUM(revenue) OVER (ORDER BY revenue DESC ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_revenue,
        SUM(revenue) OVER () AS total_revenue
    FROM product_revenue
)
SELECT 
    product_id,
    ROUND(revenue, 2) AS revenue,
    ROUND(100.0 * running_revenue / total_revenue, 2) AS running_rev_pct,
    CASE 
        WHEN (running_revenue / total_revenue) <= 0.70 THEN 'Class A (High Value)'
        WHEN (running_revenue / total_revenue) <= 0.90 THEN 'Class B (Medium Value)'
        ELSE 'Class C (Low Value)'
    END AS abc_class
FROM cumulative_revenue
ORDER BY revenue DESC
LIMIT 100;
