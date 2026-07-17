# E-commerce Customer Behavior Analytics Using PostgreSQL

An industry-standard, portfolio-grade SQL analytics project demonstrating advanced PostgreSQL techniques (Window Functions, CTEs, Self Joins, ABC Analysis, Pareto 80/20, Query Optimization, and Execution Plan Tuning) on the **Olist Brazilian E-Commerce Dataset**.

This repository is modeled after database systems and analytics workflows implemented at major e-commerce platforms like Amazon, Shopify, and Flipkart.

---

## 🌟 Features
*   **Database Schema DDL:** Fully normalized PostgreSQL database schema with strict PK, FK, NOT NULL, DEFAULT, and CHECK constraints.
*   **Performance Optimization:** Strategic indexing matching query predicates, along with a before-and-after query tuning case study using `EXPLAIN ANALYZE`.
*   **30+ Analytics Queries:** Segmented by complexity level from basic aggregations to advanced analytical patterns (e.g., Cohorts, RFM indicators, Pareto, ABC inventory classifications).
*   **Comprehensive Explanations:** Step-by-step logic breakdown, real-world business value, and execution order for every single query.

---

## 📊 Dataset Overview
The project is built around the public **Olist Brazilian E-Commerce Dataset** containing 100k anonymized orders from 2016 to 2018. It models a complex relational structure consisting of 9 files:
1.  **`customers`**: Connects orders to customer location zip codes and defines unique customer profiles (`customer_unique_id`).
2.  **`orders`**: Root table tracking lifecycle status and transition timestamps (purchase, approval, carrier, delivery, estimated).
3.  **`order_items`**: Line item detail mapping products, sellers, prices, and freight costs.
4.  **`payments`**: Details sequential transactions, payment types, installments, and paid value.
5.  **`products`**: Product dimensions and categories.
6.  **`product_category_name_translation`**: English translations for Brazilian-Portuguese category labels.
7.  **`sellers`**: Seller registries and zip codes.
8.  **`geolocation`**: Geolocation coordinates mapped to zip code prefixes.
9.  **`reviews`**: Customer survey results detailing scores and comments.

---

## 📁 Project Structure
```
ecommerce_customer_behavior_sql/
│
├── data/                                      # RAW CSV dataset files
│   └── olist_customers_dataset.csv
│
├── schema/                                    # DDL schemas and indexes
│   ├── create_tables.sql                      # Table DDL commands
│   ├── constraints.sql                        # FK, PK, and CHECK rules
│   └── indexes.sql                            # Performance tuning indices
│
├── queries/                                   # SQL scripts sorted by complexity
│   ├── 01_basic_analysis.sql                  # Section 1: Aggregations & Timelines
│   ├── 02_window_functions.sql                # Section 3: Sequence & Cumulative analytics
│   ├── 03_ctes.sql                            # Section 4: Funnels & Lifetime metrics
│   ├── 04_self_joins.sql                      # Section 5: Cross-selling & purchase intervals
│   ├── 05_business_kpis.sql                   # Sections 2 & 6: Churn, Cohorts, Pareto, ABC
│   └── 06_query_optimization.sql              # Section 7: Explain plans & performance tunings
│
├── docs/                                      # Advanced analysis documentation
│   ├── business_problem.md                    # Business statement and questions
│   ├── dataset_description.md                 # ERD and details on datatype choices
│   ├── query_explanation.md                   # Explanation for every query
│   └── execution_plan.md                      # EXPLAIN ANALYZE comparison studies
│
├── README.md                                  # Setup instructions & walkthrough
└── project_report.md                          # Executive summary & analytics results
```

---

## 🛠️ Database Setup & Installation

### Prerequisites
*   PostgreSQL 14+ installed.
*   The Olist CSV dataset downloaded from Kaggle (or placed in the `data/` folder).

### Step 1: Create Database
Connect to your PostgreSQL server and initialize the project database:
```sql
CREATE DATABASE olist_ecommerce;
\c olist_ecommerce;
```

### Step 2: Initialize Schema and Constraints
Execute DDL definitions in sequence:
```bash
psql -d olist_ecommerce -f schema/create_tables.sql
psql -d olist_ecommerce -f schema/constraints.sql
```

### Step 3: Load CSV Data
Import the CSVs into your database using the PostgreSQL `COPY` command:
```sql
\copy customers FROM 'data/olist_customers_dataset.csv' DELIMITER ',' CSV HEADER;
\copy geolocation FROM 'data/olist_geolocation_dataset.csv' DELIMITER ',' CSV HEADER;
\copy products FROM 'data/olist_products_dataset.csv' DELIMITER ',' CSV HEADER;
\copy sellers FROM 'data/olist_sellers_dataset.csv' DELIMITER ',' CSV HEADER;
\copy orders FROM 'data/olist_orders_dataset.csv' DELIMITER ',' CSV HEADER;
\copy order_items FROM 'data/olist_order_items_dataset.csv' DELIMITER ',' CSV HEADER;
\copy payments FROM 'data/olist_order_payments_dataset.csv' DELIMITER ',' CSV HEADER;
\copy reviews FROM 'data/olist_order_reviews_dataset.csv' DELIMITER ',' CSV HEADER;
\copy product_category_name_translation FROM 'data/product_category_name_translation.csv' DELIMITER ',' CSV HEADER;
```

### Step 4: Build Optimization Indexes
Apply the index configurations to optimize read latency:
```bash
psql -d olist_ecommerce -f schema/indexes.sql
```

---

## ⚡ SQL Skills Demonstrated
*   **Window Aggregations:** `SUM() OVER ()`, `LAG()`, `LEAD()`, `NTILE()`, and running window values.
*   **Advanced Analytics CTEs:** Multi-layered queries tracking Month-over-Month (MoM) revenue trends, conversion funnels, and retention.
*   **Set Theory and Joins:** Self-joins to detect order overlaps and purchase interval spacing.
*   **Strategic Indexing:** Creating B-Tree, compound, and partial indexes to speed up scans.
*   **Query Performance Profiling:** Interpreting scan nodes (`Seq Scan`, `Index Scan`, `Bitmap Heap Scan`) and join algorithms (`Hash Join`, `Merge Join`, `Nested Loop`).

---

## 📈 Key Business Insights
*   **Retention Decay:** Analysis shows significant churn within cohorts. The majority of customers are single-purchase users, pointing to an opportunity for targeted re-engagement campaigns.
*   **Pareto Principle (80/20 Rule):** The top 20% of product categories generate roughly 80% of total revenue. Strategic resource allocation should focus on maintaining inventory for these categories.
*   **Seller Bottlenecks:** A subset of low-rated sellers with slow shipping times is drag-loading delivery averages, directly correlating with lower customer review scores.
*   **Payment Optimization:** Credit cards dominate payment volumes, with longer installment plans correlating with higher average basket values.

---

## 🚀 Future Scope
*   **dbt (data build tool) Integration:** Convert queries into modular staging/marts models with data assertions.
*   **Real-time Stream Analytics:** Integrate schema with Kafka and Spark to track customer behavior in real-time.
*   **Interactive BI Dashboard:** Connect the PostgreSQL database to Tableau or PowerBI to build live dashboards of e-commerce KPI metrics.
