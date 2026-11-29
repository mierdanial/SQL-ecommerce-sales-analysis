-- 01_create_tables.sql
-- Schema for the Olist Brazilian e-commerce dataset (9 tables).
--
-- Relationships:
--   customers --< orders --< order_items >-- products >-- category_translation
--                   |            |
--                   |            +-- sellers
--                   +--< payments
--                   +--< reviews
--   geolocation links to customers and sellers by zip code prefix (no key; it has duplicates).

DROP TABLE IF EXISTS reviews, payments, order_items, orders, customers,
                     products, sellers, category_translation, geolocation CASCADE;

CREATE TABLE customers (
    customer_id              TEXT PRIMARY KEY,   -- one per order (a new id each time)
    customer_unique_id       TEXT NOT NULL,      -- the real person; use this for repeat customers
    customer_zip_code_prefix TEXT,               -- TEXT keeps leading zeros like '01001'
    customer_city            TEXT,
    customer_state           CHAR(2)
);

CREATE TABLE sellers (
    seller_id              TEXT PRIMARY KEY,
    seller_zip_code_prefix TEXT,
    seller_city            TEXT,
    seller_state           CHAR(2)
);

CREATE TABLE category_translation (
    product_category_name         TEXT PRIMARY KEY,  -- Portuguese
    product_category_name_english TEXT
);

CREATE TABLE products (
    product_id                 TEXT PRIMARY KEY,
    product_category_name      TEXT,             -- no foreign key: 2 categories are missing from the translation table
    product_name_lenght        INT,              -- (sic) spelling is from the original dataset
    product_description_lenght INT,
    product_photos_qty         INT,
    product_weight_g           INT,
    product_length_cm          INT,
    product_height_cm          INT,
    product_width_cm           INT
);

CREATE TABLE orders (
    order_id                      TEXT PRIMARY KEY,
    customer_id                   TEXT NOT NULL REFERENCES customers (customer_id),
    order_status                  TEXT,
    order_purchase_timestamp      TIMESTAMP,
    order_approved_at             TIMESTAMP,
    order_delivered_carrier_date  TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP
);

CREATE TABLE order_items (
    order_id            TEXT NOT NULL REFERENCES orders (order_id),
    order_item_id       INT  NOT NULL,           -- 1, 2, 3... for each item in the same order
    product_id          TEXT NOT NULL REFERENCES products (product_id),
    seller_id           TEXT NOT NULL REFERENCES sellers (seller_id),
    shipping_limit_date TIMESTAMP,
    price               NUMERIC(10, 2),
    freight_value       NUMERIC(10, 2),
    PRIMARY KEY (order_id, order_item_id)
);

CREATE TABLE payments (
    order_id             TEXT NOT NULL REFERENCES orders (order_id),
    payment_sequential   INT  NOT NULL,          -- an order can be paid in several parts
    payment_type         TEXT,
    payment_installments INT,
    payment_value        NUMERIC(10, 2),
    PRIMARY KEY (order_id, payment_sequential)
);

CREATE TABLE reviews (
    review_id               TEXT NOT NULL,       -- not unique in the raw data, so no primary key
    order_id                TEXT NOT NULL REFERENCES orders (order_id),
    review_score            INT CHECK (review_score BETWEEN 1 AND 5),
    review_comment_title    TEXT,
    review_comment_message  TEXT,
    review_creation_date    TIMESTAMP,
    review_answer_timestamp TIMESTAMP
);

CREATE TABLE geolocation (
    geolocation_zip_code_prefix TEXT,
    geolocation_lat             NUMERIC(18, 15),
    geolocation_lng             NUMERIC(18, 15),
    geolocation_city            TEXT,
    geolocation_state           CHAR(2)
);
