# Database Design & Dataset Description

This document outlines the schema architecture, entity relationships, normal forms, and column metadata for the PostgreSQL database representing the Olist e-commerce dataset.

---

## Entity Relationship Diagram (ERD)

The following Mermaid diagram shows the relational schema of the dataset:

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : places
    GEOLOCATION ||--o{ CUSTOMERS : locates
    GEOLOCATION ||--o{ SELLERS : locates
    ORDERS ||--|{ ORDER_ITEMS : contains
    ORDERS ||--o{ PAYMENTS : funded_by
    ORDERS ||--o{ REVIEWS : receives
    PRODUCTS ||--|{ ORDER_ITEMS : "sold in"
    SELLERS ||--|{ ORDER_ITEMS : fulfills
    PRODUCT_CATEGORY_NAME_TRANSLATION ||--o{ PRODUCTS : translates

    CUSTOMERS {
        varchar customer_id PK
        varchar customer_unique_id
        integer customer_zip_code_prefix FK
        varchar customer_city
        varchar customer_state
    }

    ORDERS {
        varchar order_id PK
        varchar customer_id FK
        varchar order_status
        timestamp order_purchase_timestamp
        timestamp order_approved_at
        timestamp order_delivered_carrier_date
        timestamp order_delivered_customer_date
        timestamp order_estimated_delivery_date
    }

    ORDER_ITEMS {
        varchar order_id PK, FK
        integer order_item_id PK
        varchar product_id FK
        varchar seller_id FK
        timestamp shipping_limit_date
        decimal price
        decimal freight_value
    }

    PAYMENTS {
        varchar order_id PK, FK
        integer payment_sequential PK
        varchar payment_type
        integer payment_installments
        decimal payment_value
    }

    REVIEWS {
        varchar review_id PK
        varchar order_id FK
        integer review_score
        varchar review_comment_title
        varchar review_comment_message
        timestamp review_creation_date
        timestamp review_answer_timestamp
    }

    PRODUCTS {
        varchar product_id PK
        varchar product_category_name FK
        integer product_name_lenght
        integer product_description_lenght
        integer product_photos_qty
        integer product_weight_g
        integer product_length_cm
        integer product_height_cm
        integer product_width_cm
    }

    SELLERS {
        varchar seller_id PK
        integer seller_zip_code_prefix FK
        varchar seller_city
        varchar seller_state
    }

    GEOLOCATION {
        integer geolocation_zip_code_prefix PK
        decimal geolocation_lat PK
        decimal geolocation_lng PK
        varchar geolocation_city
        varchar geolocation_state
    }

    PRODUCT_CATEGORY_NAME_TRANSLATION {
        varchar product_category_name PK
        varchar product_category_name_english
    }
```

---

## Relational Design Decisions & Normalization

### 1. Normalization Level (3NF)
The schema is normalized to **Third Normal Form (3NF)** with structured tables separating concerns:
*   **1NF:** All attributes are atomic. Rows are uniquely identifiable using primary keys (composite or single).
*   **2NF:** No partial dependencies exist on any composite primary key. For example, in `order_items`, `price` and `freight_value` depend on both `order_id` and `order_item_id`, and the product information itself is moved to the `products` table.
*   **3NF:** No transitive dependencies. Customer city and state are associated with `customer_zip_code_prefix` through the `geolocation` table (though the dataset contains location fields directly in the tables for historical snapshot purposes, which is a standard pattern in dimensional modeling).

### 2. Olist's Unique Customer Modeling
In Olist:
*   `customer_unique_id` represents a physical human customer.
*   `customer_id` represents a token created per checkout event.
*   The `orders` table points to `customer_id`, not `customer_unique_id`.
This design ensures that if a customer updates their address or name on checkout, the historical orders are not retroactively changed (preventing financial reporting mismatch). We can group by `customer_unique_id` to run cohort analysis and customer lifetime evaluations.

---

## Datatype Selection Rationale

1.  **`VARCHAR(32)` vs `UUID` for Identifiers:** The dataset identifiers (`order_id`, `customer_id`, `product_id`, etc.) are 32-character hexadecimal MD5 hashes. Using `VARCHAR(32)` is selected for compatibility with raw data loading, but they could be cast to standard uuid using PostgreSQL casting operations.
2.  **`DECIMAL(10, 2)` for Monetary Fields:** For `price`, `freight_value`, and `payment_value`, `DECIMAL(10,2)` is selected over `FLOAT` or `REAL`. Floating-point types can introduce binary rounding errors (e.g., `0.1 + 0.2 = 0.30000000000000004`), which is unacceptable in financial auditing.
3.  **`TIMESTAMP` for Events:** Timestamps track transaction history down to the second (e.g., `2016-09-15 12:16:38`).
4.  **`INTEGER` for Counts and Flags:** Fields like `payment_installments`, `payment_sequential`, and dimensions (`product_weight_g`) represent discrete measurements and are stored as integer types.
5.  **`NUMERIC` for Coordinates:** Latitude and longitude coordinates require high precision to accurately map sellers and customers, making double precision `NUMERIC` ideal.

---

## Data Dictionary

### Table: `customers`
| Column | Datatype | Constraints | Rationale |
| :--- | :--- | :--- | :--- |
| `customer_id` | `VARCHAR(32)` | `PRIMARY KEY` | Unique token generated per order. |
| `customer_unique_id` | `VARCHAR(32)` | `NOT NULL` | ID of the unique customer. |
| `customer_zip_code_prefix` | `INTEGER` | `NOT NULL` | Zip code reference. |
| `customer_city` | `VARCHAR(100)` | `NOT NULL` | City name. |
| `customer_state` | `VARCHAR(2)` | `NOT NULL` | Brazilian state code (2 letters). |

### Table: `orders`
| Column | Datatype | Constraints | Rationale |
| :--- | :--- | :--- | :--- |
| `order_id` | `VARCHAR(32)` | `PRIMARY KEY` | Unique order identifier. |
| `customer_id` | `VARCHAR(32)` | `REFERENCES customers(customer_id)` | Link to order customer token. |
| `order_status` | `VARCHAR(20)` | `NOT NULL` | Current status (e.g., delivered). |
| `order_purchase_timestamp` | `TIMESTAMP` | `NOT NULL` | Date/time of customer checkout. |
| `order_approved_at` | `TIMESTAMP` | | Time payment was approved. |
| `order_delivered_carrier_date` | `TIMESTAMP` | | Time handed to shipping carrier. |
| `order_delivered_customer_date`| `TIMESTAMP` | | Time customer received order. |
| `order_estimated_delivery_date`| `TIMESTAMP` | `NOT NULL` | Promised delivery deadline. |

### Table: `order_items`
| Column | Datatype | Constraints | Rationale |
| :--- | :--- | :--- | :--- |
| `order_id` | `VARCHAR(32)` | `PRIMARY KEY`, `REFERENCES orders(order_id)` | Link to orders. |
| `order_item_id` | `INTEGER` | `PRIMARY KEY` | Sequential line item number (composite PK). |
| `product_id` | `VARCHAR(32)` | `REFERENCES products(product_id)` | Product purchased. |
| `seller_id` | `VARCHAR(32)` | `REFERENCES sellers(seller_id)` | Seller fulfilling the product. |
| `shipping_limit_date` | `TIMESTAMP` | `NOT NULL` | Deadline for seller to hand to carrier. |
| `price` | `DECIMAL(10,2)`| `NOT NULL`, `CHECK(price >= 0)` | Unit price of the item. |
| `freight_value` | `DECIMAL(10,2)`| `NOT NULL`, `CHECK(freight_value >= 0)`| Shipping cost for this item. |
