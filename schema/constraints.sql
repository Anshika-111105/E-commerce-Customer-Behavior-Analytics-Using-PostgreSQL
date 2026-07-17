-- ========================================================
-- 1. FOREIGN KEY CONSTRAINTS
-- ========================================================

-- Link orders to customers
ALTER TABLE orders 
    ADD CONSTRAINT fk_orders_customers 
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id) 
    ON DELETE CASCADE;

-- Link order_items to orders
ALTER TABLE order_items 
    ADD CONSTRAINT fk_order_items_orders 
    FOREIGN KEY (order_id) REFERENCES orders(order_id) 
    ON DELETE CASCADE;

-- Link order_items to products
ALTER TABLE order_items 
    ADD CONSTRAINT fk_order_items_products 
    FOREIGN KEY (product_id) REFERENCES products(product_id) 
    ON DELETE RESTRICT;

-- Link order_items to sellers
ALTER TABLE order_items 
    ADD CONSTRAINT fk_order_items_sellers 
    FOREIGN KEY (seller_id) REFERENCES sellers(seller_id) 
    ON DELETE RESTRICT;

-- Link payments to orders
ALTER TABLE payments 
    ADD CONSTRAINT fk_payments_orders 
    FOREIGN KEY (order_id) REFERENCES orders(order_id) 
    ON DELETE CASCADE;

-- Link reviews to orders
ALTER TABLE reviews 
    ADD CONSTRAINT fk_reviews_orders 
    FOREIGN KEY (order_id) REFERENCES orders(order_id) 
    ON DELETE CASCADE;

-- Link products to category translations
-- Note: Set NULL on delete if translation is missing
ALTER TABLE products 
    ADD CONSTRAINT fk_products_category 
    FOREIGN KEY (product_category_name) REFERENCES product_category_name_translation(product_category_name) 
    ON DELETE SET NULL;


-- ========================================================
-- 2. CHECK CONSTRAINTS & VALIDATIONS
-- ========================================================

-- Ensure order item price is non-negative
ALTER TABLE order_items 
    ADD CONSTRAINT check_order_item_price 
    CHECK (price >= 0);

-- Ensure order item freight value is non-negative
ALTER TABLE order_items 
    ADD CONSTRAINT check_order_item_freight 
    CHECK (freight_value >= 0);

-- Ensure payment value is non-negative
ALTER TABLE payments 
    ADD CONSTRAINT check_payment_value 
    CHECK (payment_value >= 0);

-- Ensure installments is positive
ALTER TABLE payments 
    ADD CONSTRAINT check_payment_installments 
    CHECK (payment_installments >= 0);

-- Validate review score range (1 to 5)
ALTER TABLE reviews 
    ADD CONSTRAINT check_review_score 
    CHECK (review_score BETWEEN 1 AND 5);

-- Validate order status lifecycle values
ALTER TABLE orders 
    ADD CONSTRAINT check_order_status_values 
    CHECK (order_status IN ('created', 'approved', 'invoiced', 'processing', 'shipped', 'delivered', 'unavailable', 'canceled'));

-- Validate payment types
ALTER TABLE payments 
    ADD CONSTRAINT check_payment_type_values 
    CHECK (payment_type IN ('credit_card', 'boleto', 'voucher', 'debit_card', 'not_defined'));
