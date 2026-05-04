-- ============================================================
-- GDPR-Safe E-Commerce Analytics Database
-- Author: Ruban Buddha Kanmani Rajan
-- Description: Creates all tables and loads sample data
-- Run this first before any query files
-- Compatible with: SQLite, PostgreSQL, MySQL
-- ============================================================

-- ── Drop tables if they exist (clean start) ──────────────────
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS customers;

-- ── Create customers table ────────────────────────────────────
CREATE TABLE customers (
    customer_id    INTEGER PRIMARY KEY,
    first_name     VARCHAR(50)  NOT NULL,
    last_name      VARCHAR(50)  NOT NULL,
    email          VARCHAR(100) UNIQUE,
    country        VARCHAR(50),
    city           VARCHAR(50),
    age            INTEGER      CHECK (age BETWEEN 18 AND 100),
    gender         VARCHAR(20),
    signup_date    DATE,
    loyalty_tier   VARCHAR(20)  CHECK (loyalty_tier IN ('Bronze','Silver','Gold','Platinum'))
);

-- ── Create products table ─────────────────────────────────────
CREATE TABLE products (
    product_id       VARCHAR(10)  PRIMARY KEY,
    product_name     VARCHAR(100) NOT NULL,
    category         VARCHAR(50),
    subcategory      VARCHAR(50),
    unit_price       DECIMAL(10,2) NOT NULL,
    cost_price       DECIMAL(10,2),
    supplier_country VARCHAR(50),
    stock_quantity   INTEGER      DEFAULT 0,
    rating           DECIMAL(3,1) CHECK (rating BETWEEN 0 AND 5)
);

-- ── Create orders table ───────────────────────────────────────
CREATE TABLE orders (
    order_id         VARCHAR(10)  PRIMARY KEY,
    customer_id      INTEGER      REFERENCES customers(customer_id),
    order_date       DATE         NOT NULL,
    status           VARCHAR(20)  CHECK (status IN ('Delivered','Returned','Cancelled','Pending')),
    shipping_country VARCHAR(50),
    shipping_city    VARCHAR(50),
    delivery_days    INTEGER,
    discount_pct     DECIMAL(5,2) DEFAULT 0
);

-- ── Create order_items table ──────────────────────────────────
CREATE TABLE order_items (
    item_id    VARCHAR(10)   PRIMARY KEY,
    order_id   VARCHAR(10)   REFERENCES orders(order_id),
    product_id VARCHAR(10)   REFERENCES products(product_id),
    quantity   INTEGER       NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10,2) NOT NULL
);

-- ── Verify tables created ─────────────────────────────────────
SELECT 'Tables created successfully' AS status;
