-- ============================================================
-- BASIC QUERIES — Level 1
-- Author: Ruban Buddha Kanmani Rajan
-- Topics: SELECT, WHERE, ORDER BY, GROUP BY, aggregate functions
-- ============================================================


-- ────────────────────────────────────────────────────────────
-- Q1: Total number of customers by country
-- Business question: Which countries have the most customers?
-- ────────────────────────────────────────────────────────────
SELECT
    country,
    COUNT(customer_id)              AS total_customers,
    ROUND(COUNT(customer_id) * 100.0 / SUM(COUNT(customer_id)) OVER (), 1) AS pct_of_total
FROM customers
GROUP BY country
ORDER BY total_customers DESC;

/*
Expected insight: Germany is the largest market.
*/


-- ────────────────────────────────────────────────────────────
-- Q2: Customer distribution by loyalty tier
-- Business question: What is the breakdown of loyalty tiers?
-- ────────────────────────────────────────────────────────────
SELECT
    loyalty_tier,
    COUNT(*)            AS customer_count,
    ROUND(AVG(age), 1)  AS avg_age,
    MIN(age)            AS youngest,
    MAX(age)            AS oldest
FROM customers
GROUP BY loyalty_tier
ORDER BY
    CASE loyalty_tier
        WHEN 'Bronze'   THEN 1
        WHEN 'Silver'   THEN 2
        WHEN 'Gold'     THEN 3
        WHEN 'Platinum' THEN 4
    END;

/*
Expected insight: Platinum customers tend to be older (more established professionals).
*/


-- ────────────────────────────────────────────────────────────
-- Q3: Product catalogue overview by category
-- Business question: How many products and what price range per category?
-- ────────────────────────────────────────────────────────────
SELECT
    category,
    COUNT(product_id)           AS product_count,
    ROUND(MIN(unit_price), 2)   AS min_price,
    ROUND(MAX(unit_price), 2)   AS max_price,
    ROUND(AVG(unit_price), 2)   AS avg_price,
    ROUND(AVG(rating), 2)       AS avg_rating,
    SUM(stock_quantity)         AS total_stock
FROM products
GROUP BY category
ORDER BY product_count DESC;


-- ────────────────────────────────────────────────────────────
-- Q4: Orders summary by status
-- Business question: What percentage of orders are successful?
-- ────────────────────────────────────────────────────────────
SELECT
    status,
    COUNT(order_id)    AS order_count,
    ROUND(COUNT(order_id) * 100.0 / (SELECT COUNT(*) FROM orders), 1) AS pct
FROM orders
GROUP BY status
ORDER BY order_count DESC;

/*
Expected insight: Track return and cancellation rates.
Target: Delivered > 90%, Returns < 7%, Cancellations < 3%
*/


-- ────────────────────────────────────────────────────────────
-- Q5: Monthly order volume in 2024
-- Business question: Is the business growing month over month?
-- ────────────────────────────────────────────────────────────
SELECT
    STRFTIME('%Y-%m', order_date)   AS year_month,   -- SQLite syntax
    -- DATE_FORMAT(order_date,'%Y-%m') AS year_month  -- MySQL syntax
    -- TO_CHAR(order_date,'YYYY-MM')  AS year_month  -- PostgreSQL syntax
    COUNT(order_id)                 AS total_orders,
    COUNT(DISTINCT customer_id)     AS unique_customers
FROM orders
GROUP BY STRFTIME('%Y-%m', order_date)
ORDER BY year_month;

/*
Expected insight: Identify seasonal patterns and growth trends.
*/


-- ────────────────────────────────────────────────────────────
-- Q6: Top 10 most ordered products
-- Business question: Which products drive the most volume?
-- ────────────────────────────────────────────────────────────
SELECT
    p.product_id,
    p.product_name,
    p.category,
    SUM(oi.quantity)        AS total_units_sold,
    COUNT(oi.item_id)       AS times_ordered,
    p.stock_quantity        AS current_stock
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
GROUP BY p.product_id, p.product_name, p.category, p.stock_quantity
ORDER BY total_units_sold DESC
LIMIT 10;


-- ────────────────────────────────────────────────────────────
-- Q7: Average delivery time by shipping country
-- Business question: Where are our delivery delays happening?
-- ────────────────────────────────────────────────────────────
SELECT
    shipping_country,
    COUNT(order_id)                 AS total_orders,
    ROUND(AVG(delivery_days), 1)    AS avg_delivery_days,
    MIN(delivery_days)              AS fastest,
    MAX(delivery_days)              AS slowest
FROM orders
WHERE status = 'Delivered'
GROUP BY shipping_country
ORDER BY avg_delivery_days DESC;

/*
Expected insight: International shipping (Japan, Nigeria, UAE) takes significantly longer.
Consider regional warehouses for high-volume markets.
*/


-- ────────────────────────────────────────────────────────────
-- Q8: Customers who signed up each year
-- Business question: How has customer acquisition grown?
-- ────────────────────────────────────────────────────────────
SELECT
    STRFTIME('%Y', signup_date)  AS signup_year,
    COUNT(customer_id)           AS new_customers,
    COUNT(CASE WHEN gender = 'Female' THEN 1 END) AS female_customers,
    COUNT(CASE WHEN gender = 'Male'   THEN 1 END) AS male_customers
FROM customers
GROUP BY STRFTIME('%Y', signup_date)
ORDER BY signup_year;
