# Project Report: E-commerce Customer Behavior Analytics using PostgreSQL

## Executive Summary
This project presents an enterprise-grade customer behavior analytics database system designed using **PostgreSQL** based on the **Olist Brazilian E-Commerce Dataset** (100k transactions from 2016 to 2018). 

By implementing structured schemas, foreign key relationships, strategic indexes, and advanced SQL query patterns (including Window functions, chained CTEs, and self-joins), this project solves practical retail analytics challenges such as customer cohort retention tracking, lifetime value optimization, and logistics bottlenecks.

---

## 1. Introduction & E-Commerce Context
In the marketplace retail sector, customer acquisition costs (CAC) are high, and shipping overheads can erode thin margins. Understanding user interaction behavior, order sizes, product inventory performance, and shipping latency is critical. 

This project implements a normalized PostgreSQL transactional database containing customer profiles, order workflows, line items, payment gateways, seller locations, and reviews. The SQL workload extracts metrics that simulate reporting systems inside platforms like Amazon, Walmart, and Shopify.

---

## 2. Business Problem Definition
The database system addresses several key operational objectives:
*   **Customer Retention & Churn:** Cohort monitoring to track customer purchase habits over monthly spans.
*   **Logistics & Fulfillment Latency:** Isolating sellers and states responsible for shipping delays, and tracing their correlation with low review scores.
*   **Inventory Concentration & Classifications:** Applying analytical tools like **Pareto (80/20)** and **ABC Classifications** to optimize stock holding.
*   **Basket Optimization:** Correlating payment methods and installment options with Average Basket Values (ABV).

---

## 3. Database Design & Relational Schema
The relational model consists of 9 fully normalized entities:
*   `customers` and `sellers` are linked to a central `geolocation` look-up table.
*   An `orders` master record represents each checkout. Olist uses a separate `customer_id` token per checkout order to lock customer shipping addresses chronologically, preserving data history while mapping to a logical `customer_unique_id`.
*   `order_items` details unit prices and freight costs for each product line.
*   `payments` records payment methods, installment choices, and monetary values.
*   `reviews` registers customer satisfaction scores.

For a detailed data dictionary and database diagram, refer to the [Dataset Description](file:///c:/Users/hp/OneDrive/Desktop/Code/E-commerce%20Customer%20Behavior%20Analytics/ecommerce_customer_behavior_sql/docs/dataset_description.md) file.

---

## 4. SQL Concepts Demonstrated

### A. Window Functions
Implemented to track running totals (revenue, customer counts), assign category best-seller ranks, evaluate transaction intervals using `LAG` and `LEAD`, and segment customers into spend deciles using `NTILE`.

### B. Chained CTEs (Common Table Expressions)
Utilized to break down complex multi-step computations (such as Monthly Cohort Retention grids, Customer Lifetime Value, and Month-over-Month growth metrics) into clean, human-readable pipelines.

### C. Self Joins
Leveraged to track duplicate same-day transactions by customer accounts, locate local category demand hotspots, and compare competing merchant pricing in the same city.

---

## 5. Key Metrics & Business Insights

### Cohort Retention Trend
The cohort analysis reveals a significant churn curve. Roughly **94% to 96%** of customers represent single-purchase users, meaning that very few cohorts maintain active returning rates past Month 1. This suggests that marketing spend should pivot from customer acquisition to repeat-purchase incentives and retention campaigns.

### Pareto & ABC Inventory Distribution
The Pareto (80/20) analysis verifies that a small fraction of category departments (e.g., housewares, health & beauty, sports & leisure) contribute to **80% of total revenue**. The ABC classification labels the top 70% of active catalog SKU ids as Class A, highlighting the critical SKUs that require strict safety stock controls.

### Logistics Bottlenecks & Customer Satisfaction
A direct correlation exists between delivery delay days and poor review scores. Average fulfillment time sits at **~12 days**. Sellers with avg shipping timelines > 20 days consistently average review scores below **2.5**, suggesting a need to set strict shipping SLAs.

---

## 6. Query Optimization & Indexing Results
By creating strategic B-tree indexes on foreign keys (`idx_order_items_product_id`, `idx_order_items_seller_id`, `idx_reviews_order_id`) and timestamps (`idx_orders_purchase_timestamp`), we tuned performance on critical join and query operations.

Using `EXPLAIN ANALYZE` profiling:
*   **Datetime Filter Optimization:** Changing a non-SARGable date function to a range query switched the execution node from a **Sequential Scan** to an **Index Scan**, improving performance **~18.7x** (from 43.15 ms down to 2.31 ms).
*   **Multi-Table Join Optimization:** Creating indexes on join keys replaced expensive hash tables and sequential scans with index nested loops, reducing execution times from **243.50 ms** down to **19.12 ms**.

For detailed case studies and plan outputs, refer to the [Execution Plan Analysis](file:///c:/Users/hp/OneDrive/Desktop/Code/E-commerce%20Customer%20Behavior%20Analytics/ecommerce_customer_behavior_sql/docs/execution_plan.md).

---

## 7. Key Learnings
1.  **Normalization vs Performance:** High normalization (3NF) reduces redundant storage and maintains data integrity but introduces multiple table joins. Indexing key join columns is essential to keep read query times down.
2.  **Writing SARGable Queries:** Avoid wrapping database columns in functions inside `WHERE` clauses. Rewriting queries to use simple ranges allows the optimizer to utilize indexes.
3.  **CTE Readability:** Chained CTEs act as clear self-documenting subqueries, improving code maintenance for data engineering teams.

---

## 8. Future Improvements
*   **Analytical Marts with dbt:** Implement a data transformation pipeline to materialize the window and cohort aggregations as daily tables to improve BI speed.
*   **Partitioning orders by year:** Partitioning the `orders` table by year can reduce indexing overhead and speed up chronological scans.
*   **Dimensional Modeling:** Transition the current schema into a dimensional star schema (Fact and Dimension tables) to improve performance for business intelligence tools.

---

## 9. Conclusion
This project establishes a clean, high-performance database schema and analytics engine using PostgreSQL. By tracking key e-commerce metrics and optimizing complex queries, the system demonstrates how database indexing, query planning, and advanced SQL features can provide deep business insights while keeping query runtimes fast under heavy production database loads.
