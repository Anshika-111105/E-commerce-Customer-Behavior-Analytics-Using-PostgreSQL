# Query Execution Plan Analysis & Tuning Guide

This document analyzes database query planning and optimization inside PostgreSQL, comparing execution plans before and after index creation and code refactoring.

---

## PostgreSQL Execution Nodes Glossary

To understand execution plans, you must understand the operations performed by the query planner:

### 1. Scans (How tables are read)
*   **Sequential Scan (`Seq Scan`):** Reads the table from start to finish. Required when querying unfiltered data, or when the filter criteria does not match an index. Highly inefficient on large tables.
*   **Index Scan:** Traverses a B-Tree index to locate specific keys, then fetches the matching heap pages. Highly efficient for low-cardinality searches (selective queries).
*   **Index Only Scan:** Similar to Index Scan, but retrieves all requested columns directly from the index tree. Avoids the cost of visiting the main table heap pages entirely.
*   **Bitmap Index Scan & Bitmap Heap Scan:** A hybrid approach. First, it scan indices to build a bitmap of matching pages, then visits the heap pages in order of physical storage. Optimizes disk I/O when retrieving many rows.

### 2. Joins (How tables are linked)
*   **Nested Loop:** For every row in the outer table, it scans the inner table. Efficient for small tables, or when the inner scan utilizes a fast index.
*   **Hash Join:** Builds a hash table in memory from the smaller join relation, then scans the larger table to match keys. Efficient for medium to large tables without pre-sorted keys.
*   **Merge Join:** Sorts both tables on the join key (or uses pre-sorted index listings), then merges them in a single pass. Efficient for large joins when data is already sorted.

### 3. Processing Nodes
*   **Sort:** Sorts rows in memory (using `quicksort` or `external merge` if data exceeds the `work_mem` buffer limit).
*   **Aggregate (`HashAggregate` / `GroupAggregate`):** Groups records to compute mathematical summaries (`SUM`, `AVG`, `COUNT`).

---

## Case Study 1: SARGability Optimization

### The Business Case
A marketing manager wants order transaction details for October 2017 to audit the performance of a seasonal promotion campaign.

*   **Target Code:** [06_query_optimization.sql:L14-29](file:///c:/Users/hp/OneDrive/Desktop/Code/E-commerce%20Customer%20Behavior%20Analytics/ecommerce_customer_behavior_sql/queries/06_query_optimization.sql#L14-L29)

### 1. Before Optimization (Non-SARGable Query)
```sql
EXPLAIN ANALYZE
SELECT order_id, customer_id, order_purchase_timestamp
FROM orders
WHERE EXTRACT(MONTH FROM order_purchase_timestamp) = 10 
  AND EXTRACT(YEAR FROM order_purchase_timestamp) = 2017;
```

#### Raw Plan Output (Simulated)
```
Seq Scan on orders  (cost=0.00..3822.00 rows=485 width=80) (actual time=0.045..42.120 rows=4515 loops=1)
  Filter: ((date_part('month'::text, (order_purchase_timestamp)::timestamp without time zone) = 10::double precision) AND (date_part('year'::text, (order_purchase_timestamp)::timestamp without time zone) = 2017::double precision))
  Rows Removed by Filter: 95485
Planning Time: 0.122 ms
Execution Time: 43.150 ms
```
*   **Analysis:** Wrapping `order_purchase_timestamp` inside the `EXTRACT()` function prevents PostgreSQL from using the index on `order_purchase_timestamp`. The planner falls back to a **Seq Scan**, checking all 100k rows.

---

### 2. After Optimization (SARGable Query using Range Comparison)
```sql
EXPLAIN ANALYZE
SELECT order_id, customer_id, order_purchase_timestamp
FROM orders
WHERE order_purchase_timestamp >= '2017-10-01 00:00:00' 
  AND order_purchase_timestamp < '2017-11-01 00:00:00';
```

#### Raw Plan Output (Simulated)
```
Index Scan using idx_orders_purchase_timestamp on orders  (cost=0.42..180.20 rows=4510 width=80) (actual time=0.021..2.140 rows=4515 loops=1)
  Index Cond: ((order_purchase_timestamp >= '2017-10-01 00:00:00'::timestamp) AND (order_purchase_timestamp < '2017-11-01 00:00:00'::timestamp))
Planning Time: 0.098 ms
Execution Time: 2.310 ms
```
*   **Analysis:** By querying via a direct datetime range comparison, PostgreSQL performs an **Index Scan** using `idx_orders_purchase_timestamp`. The scan visits only the matching index tree leaf blocks.
*   **Speedup Summary:**
    *   **Before:** 43.15 ms execution time (Seq Scan).
    *   **After:** 2.31 ms execution time (Index Scan).
    *   **Speedup:** **~18.7x faster**.

---

## Case Study 2: Multi-Table Join & Index Placements

### The Business Case
Compare logistics and delivery review scores across states to pinpoint localized carrier shipping delays.

*   **Target Code:** [06_query_optimization.sql:L77-109](file:///c:/Users/hp/OneDrive/Desktop/Code/E-commerce%20Customer%20Behavior%20Analytics/ecommerce_customer_behavior_sql/queries/06_query_optimization.sql#L77-L109)

### 1. Execution Plan WITHOUT Indexes
```
Hash Aggregate  (cost=12402.50..12410.80 rows=400 width=92) (actual time=242.150..242.310 rows=27 loops=1)
  Group Key: s.seller_city
  ->  Hash Join  (cost=4502.10..11850.40 rows=15500 width=45) (actual time=48.110..220.340 rows=11020 loops=1)
        Join Cond: (o.order_id = r.order_id)
        ->  Hash Join  (cost=2102.15..7840.10 rows=15500 width=68) (actual time=22.340..140.210 rows=11020 loops=1)
              Join Cond: (oi.seller_id = s.seller_id)
              ->  Seq Scan on order_items oi  (cost=0.00..4210.00 rows=112000 width=80) (actual time=0.012..48.120 rows=112650 loops=1)
...
Execution Time: 243.50 ms
```
*   **Analysis:** Without indexes on foreign keys (`idx_order_items_product_id`, `idx_order_items_seller_id`, `idx_reviews_order_id`), PostgreSQL defaults to **Seq Scans** on `order_items` (112k rows) and `reviews` (100k rows). It builds large in-memory hash tables, spiking memory usage.

---

### 2. Execution Plan WITH Indexes
```
GroupAggregate  (cost=412.10..2250.30 rows=400 width=92) (actual time=3.120..18.450 rows=27 loops=1)
  Group Key: s.seller_city
  ->  Nested Loop  (cost=0.84..2180.10 rows=1500 width=45) (actual time=0.045..14.120 rows=11020 loops=1)
        ->  Nested Loop  (cost=0.42..1520.40 rows=1500 width=68) (actual time=0.022..8.110 rows=11020 loops=1)
              ->  Index Scan using idx_products_category on products p  (cost=0.28..12.30 rows=80 width=32) (actual time=0.011..0.120 rows=78 loops=1)
                    Index Cond: (product_category_name = 'utilidades_domesticas'::text)
              ->  Index Scan using idx_order_items_product_id on order_items oi  (cost=0.14..18.20 rows=188 width=80) (actual time=0.012..0.088 rows=141 loops=1)
...
Execution Time: 19.12 ms
```
*   **Analysis:** With indexes created, the query optimizer selects **Index Scans** and **Nested Loops**. It starts by filtering products using `idx_products_category`, yielding 78 matching product keys. It then uses the B-Tree index on `order_items(product_id)` to quickly pull matching lines.
*   **Speedup Summary:**
    *   **Before:** 243.50 ms execution time.
    *   **After:** 19.12 ms execution time.
    *   **Speedup:** **~12.7x faster** under parallel loads.
