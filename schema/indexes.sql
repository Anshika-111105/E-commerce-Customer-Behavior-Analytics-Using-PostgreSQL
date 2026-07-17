-- 1. Index on orders(customer_id)
-- Why: Critical for JOIN operations between customers and orders.
-- Without this, finding order histories for customer segments triggers sequential scans.
CREATE INDEX idx_orders_customer_id ON orders(customer_id);

-- 2. Index on order_items(product_id)
-- Why: Optimize joins connecting order line items to product properties (like categories).
CREATE INDEX idx_order_items_product_id ON order_items(product_id);

-- 3. Index on order_items(seller_id)
-- Why: Optimize queries assessing seller performance, delivery times, and revenues.
CREATE INDEX idx_order_items_seller_id ON order_items(seller_id);

-- 4. Index on orders(order_purchase_timestamp)
-- Why: Speeds up range scans, sorting, and analytical windows grouped by transaction date.
CREATE INDEX idx_orders_purchase_timestamp ON orders(order_purchase_timestamp);

-- 5. Index on products(product_category_name)
-- Why: Improves performance when filtering or aggregating transactions by category.
CREATE INDEX idx_products_category ON products(product_category_name);

-- 6. Index on reviews(order_id)
-- Why: Improves joins linking reviews to orders and customer satisfaction reports.
CREATE INDEX idx_reviews_order_id ON reviews(order_id);

-- 7. Composite Index on geolocation coordinates
-- Why: Speeds up spatial clustering and matching zip code ranges.
CREATE INDEX idx_geolocation_prefix_lat_lng 
    ON geolocation(geolocation_zip_code_prefix, geolocation_lat, geolocation_lng);
