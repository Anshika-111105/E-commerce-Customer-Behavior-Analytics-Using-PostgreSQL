# Business Problem Statement: E-Commerce Customer Behavior Analytics

## Context
At multinational e-commerce platforms like Amazon, Walmart, or Shopify, optimization of customer journeys, seller operations, logistics efficiency, and inventory health is central to keeping transaction margins healthy. 

This project uses data from Olist, a Brazilian e-commerce department store integrator, which operates as a SaaS platform connecting small businesses across Brazil to leading marketplaces. 

In this ecosystem, Olist is responsible for:
1.  Onboarding sellers and listing their products.
2.  Publishing products to major marketplaces.
3.  Managing the order lifecycle from checkout to fulfillment.
4.  Gathering customer reviews and feedback.

Understanding the behavior of customers, performance of sellers, and shipping overheads is critical to decreasing churn, maximizing Customer Lifetime Value (CLV), and weeding out operational bottlenecks.

---

## The Business Challenges

### 1. Retention & Customer Loyalty
E-commerce businesses spend significantly on customer acquisition (CAC). If customers make a single purchase and never return, the business model becomes unsustainable. We need to identify cohort retention curves, calculate customer repeat purchase rates, and isolate factors that drive repeat visits.

### 2. Operational Bottlenecks (Fulfillment)
Olist works with third-party sellers and logistics partners. Slow deliveries, delayed shipments, and incorrect estimations degrade customer satisfaction. We need to identify sellers responsible for bottlenecks, evaluate delivery delays by state, and check how shipping latencies impact review scores.

### 3. Product Inventory & Revenue Concentration
Not all products contribute equally to revenue. Underperforming inventory ties up capital, while high-demand items must never run out of stock. We need to apply retail frameworks like **Pareto Analysis (80/20 Rule)** and **ABC Inventory Classification** to categorize products based on revenue impact.

### 4. Payment Options and Basket Size
Does offering multi-month installment plans encourage larger average basket values (ABV)? We need to study payment methods and installment options to determine if they impact total customer spend.

---

## Key Questions Addressed in the SQL Workload

### Section 1: Basic Analysis
*   What is the total revenue generated?
*   How many unique customers have purchased from our platform?
*   What is the average order value (AOV)?
*   How many orders are placed per month?
*   What are the top selling products and categories?
*   What is the daily and monthly sales trend?
*   What is the average order-to-delivery duration?
*   What is the percentage of cancelled orders?

### Section 2: Intermediate SQL (Grouping & Subqueries)
*   Who are the repeat customers vs. one-time shoppers?
*   Which customers are currently inactive (no purchases in the last 6 months)?
*   Which cities and states yield the highest order density?
*   What is the average payment value by payment type?
*   Which categories generate the most revenue?
*   Who are our highest spending customers?

### Section 3: Window Functions
*   How does cumulative revenue grow day-over-day?
*   What is the daily running total of unique customers?
*   What are the top 3 selling products inside each product category?
*   How do sellers rank dynamically month-over-month by revenue?
*   How does each order rank in a customer's purchasing history?
*   What is the time gap between successive purchases for repeat buyers?
*   What is the next purchase date for every customer transaction?
*   What is the 7-day moving average of sales?

### Section 4: Common Table Expressions (CTEs)
*   What is the Customer Lifetime Value (CLV) per cohort?
*   What is the Month-over-Month (MoM) revenue growth rate?
*   What is the customer signup/first order growth rate?
*   What is the average basket size (number of items) and value per order?
*   Who are the top 5% repeat customers, and what is their purchase frequency?

### Section 5: Self Joins
*   Which customers bought multiple items of the same product category on the same day?
*   Are there duplicate/split orders placed by the same customer on the same day?
*   Which sellers based in the same city compete in the same product category?
*   What is the average time elapsed between customer orders?

### Section 6: Advanced Business Analytics
*   How does Year-over-Year (YoY) revenue compare?
*   What is the monthly cohort retention grid?
*   What is the Customer Churn Rate?
*   What is the repeat purchase rate?
*   What is the Pareto (80/20) category and customer distribution?
*   How do we classify products under Class A, B, and C based on revenue?
*   Who are the fastest-delivering sellers and the lowest-rated sellers?

### Section 7: Query Optimization
*   How do index placements affect query performance on large-scale joins (e.g., matching customers, reviews, and geolocation coordinates)?
*   What are the execution plans (Explain Plan) before and after optimization?
