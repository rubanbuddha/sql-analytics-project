-- ============================================================
-- INTERMEDIATE QUERIES — Level 2
-- Author: Ruban Buddha Kanmani Rajan
-- Topics: JOINs, Subqueries, CTEs, CASE WHEN, date functions
-- ============================================================


-- ────────────────────────────────────────────────────────────
-- Q9: Total revenue per customer (with customer details)
-- Concepts: JOIN, aggregate, calculated columns
-- ────────────────────────────────────────────────────────────
SELECT
    c.customer_id,
    c.first_name || ' ' || c.last_name    AS customer_name,
    c.country,
    c.loyalty_tier,
    COUNT(DISTINCT o.order_id)             AS total_orders,
    SUM(oi.quantity * oi.unit_price)       AS gross_revenue,
    SUM(oi.quantity * oi.unit_price *
        (1 - o.discount_pct / 100.0))      AS net_revenue,
    ROUND(AVG(o.discount_pct), 1)          AS avg_discount_pct
FROM customers c
LEFT JOIN orders o     ON c.customer_id = o.customer_id
LEFT JOIN order_items oi ON o.order_id  = oi.order_id
WHERE o.status = 'Delivered'
GROUP BY c.customer_id, customer_name, c.country, c.loyalty_tier
ORDER BY net_revenue DESC;

/*
Key insight: Platinum customers generate disproportionately more revenue.
*/


-- ────────────────────────────────────────────────────────────
-- Q10: Revenue and profit per product
-- Concepts: JOIN, calculated profit margin
-- ────────────────────────────────────────────────────────────
SELECT
    p.product_id,
    p.product_name,
    p.category,
    SUM(oi.quantity)                                    AS units_sold,
    SUM(oi.quantity * oi.unit_price)                    AS total_revenue,
    SUM(oi.quantity * p.cost_price)                     AS total_cost,
    SUM(oi.quantity * (oi.unit_price - p.cost_price))   AS gross_profit,
    ROUND(
        SUM(oi.quantity * (oi.unit_price - p.cost_price))
        / NULLIF(SUM(oi.quantity * oi.unit_price), 0) * 100
    , 1)                                                AS profit_margin_pct
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
JOIN orders o   ON oi.order_id   = o.order_id
WHERE o.status = 'Delivered'
GROUP BY p.product_id, p.product_name, p.category
ORDER BY gross_profit DESC;

/*
Key insight: Digital products (courses) have 100% margin — no cost price.
Physical electronics have high revenue but moderate margins.
*/


-- ────────────────────────────────────────────────────────────
-- Q11: CTE — Monthly revenue trend with growth rate
-- Concepts: CTE, LAG window function, growth calculation
-- ────────────────────────────────────────────────────────────
WITH monthly_revenue AS (
    SELECT
        STRFTIME('%Y-%m', o.order_date)             AS month,
        SUM(oi.quantity * oi.unit_price *
            (1 - o.discount_pct / 100.0))           AS revenue,
        COUNT(DISTINCT o.order_id)                  AS orders,
        COUNT(DISTINCT o.customer_id)               AS active_customers
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.status = 'Delivered'
    GROUP BY STRFTIME('%Y-%m', o.order_date)
)
SELECT
    month,
    ROUND(revenue, 2)                               AS revenue,
    orders,
    active_customers,
    ROUND(revenue - LAG(revenue) OVER (ORDER BY month), 2)   AS revenue_change,
    ROUND(
        (revenue - LAG(revenue) OVER (ORDER BY month))
        / NULLIF(LAG(revenue) OVER (ORDER BY month), 0) * 100
    , 1)                                            AS growth_pct
FROM monthly_revenue
ORDER BY month;

/*
Key insight: Track month-over-month growth.
Negative growth months need investigation (promotions? seasonality?).
*/


-- ────────────────────────────────────────────────────────────
-- Q12: Customer segmentation by purchase behaviour
-- Concepts: CASE WHEN, subquery, customer segmentation
-- ────────────────────────────────────────────────────────────
WITH customer_stats AS (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name  AS customer_name,
        c.loyalty_tier,
        c.country,
        COUNT(DISTINCT o.order_id)           AS order_count,
        SUM(oi.quantity * oi.unit_price *
            (1 - o.discount_pct / 100.0))    AS total_spent,
        MAX(o.order_date)                    AS last_order_date
    FROM customers c
    LEFT JOIN orders o ON c.customer_id = o.customer_id
        AND o.status = 'Delivered'
    LEFT JOIN order_items oi ON o.order_id = oi.order_id
    GROUP BY c.customer_id, customer_name, c.loyalty_tier, c.country
)
SELECT
    customer_id,
    customer_name,
    loyalty_tier,
    country,
    order_count,
    ROUND(total_spent, 2)   AS total_spent,
    last_order_date,
    CASE
        WHEN total_spent >= 5000 AND order_count >= 5  THEN 'Champion'
        WHEN total_spent >= 2000 AND order_count >= 3  THEN 'Loyal'
        WHEN total_spent >= 500  AND order_count >= 2  THEN 'Potential'
        WHEN order_count = 1                           THEN 'New'
        ELSE                                                'At Risk'
    END AS customer_segment
FROM customer_stats
ORDER BY total_spent DESC;

/*
Key insight: Segment customers to tailor marketing campaigns.
Champions → VIP treatment. At Risk → win-back campaigns.
*/


-- ────────────────────────────────────────────────────────────
-- Q13: Products frequently bought together
-- Concepts: SELF JOIN, co-occurrence analysis
-- ────────────────────────────────────────────────────────────
SELECT
    p1.product_name     AS product_a,
    p2.product_name     AS product_b,
    COUNT(*)            AS times_bought_together
FROM order_items oi1
JOIN order_items oi2 ON oi1.order_id   = oi2.order_id
                     AND oi1.product_id < oi2.product_id
JOIN products p1     ON oi1.product_id = p1.product_id
JOIN products p2     ON oi2.product_id = p2.product_id
GROUP BY p1.product_name, p2.product_name
HAVING times_bought_together >= 2
ORDER BY times_bought_together DESC
LIMIT 15;

/*
Key insight: Product recommendations engine.
Items bought together can drive "frequently bought with" features.
*/


-- ────────────────────────────────────────────────────────────
-- Q14: Average order value by customer loyalty tier
-- Concepts: multi-table JOIN, grouping by dimension
-- ────────────────────────────────────────────────────────────
SELECT
    c.loyalty_tier,
    COUNT(DISTINCT o.order_id)                              AS total_orders,
    COUNT(DISTINCT c.customer_id)                           AS total_customers,
    ROUND(SUM(oi.quantity * oi.unit_price) /
          COUNT(DISTINCT o.order_id), 2)                    AS avg_order_value,
    ROUND(SUM(oi.quantity * oi.unit_price) /
          COUNT(DISTINCT c.customer_id), 2)                 AS avg_revenue_per_customer
FROM customers c
JOIN orders o     ON c.customer_id = o.customer_id
JOIN order_items oi ON o.order_id  = oi.order_id
WHERE o.status = 'Delivered'
GROUP BY c.loyalty_tier
ORDER BY avg_order_value DESC;

/*
Key insight: Platinum customers have significantly higher AOV.
Invest in loyalty programme to upgrade Silver → Gold → Platinum.
*/


-- ────────────────────────────────────────────────────────────
-- Q15: Return rate by product category
-- Concepts: conditional aggregation, CASE WHEN in aggregate
-- ────────────────────────────────────────────────────────────
SELECT
    p.category,
    COUNT(DISTINCT o.order_id)                              AS total_orders,
    COUNT(DISTINCT CASE WHEN o.status = 'Returned'
                   THEN o.order_id END)                     AS returned_orders,
    ROUND(
        COUNT(DISTINCT CASE WHEN o.status = 'Returned'
                       THEN o.order_id END) * 100.0
        / COUNT(DISTINCT o.order_id)
    , 1)                                                    AS return_rate_pct
FROM products p
JOIN order_items oi ON p.product_id = oi.product_id
JOIN orders o       ON oi.order_id  = o.order_id
GROUP BY p.category
HAVING total_orders >= 2
ORDER BY return_rate_pct DESC;
