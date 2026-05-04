-- ============================================================
-- ADVANCED QUERIES — Level 3
-- Author: Ruban Buddha Kanmani Rajan
-- Topics: Window functions, RFM analysis, ranking, running totals,
--         cohort analysis, inventory alerts
-- ============================================================


-- ────────────────────────────────────────────────────────────
-- Q16: Window functions — Revenue ranking per category
-- Concepts: RANK(), DENSE_RANK(), PARTITION BY
-- ────────────────────────────────────────────────────────────
WITH product_revenue AS (
    SELECT
        p.category,
        p.product_name,
        SUM(oi.quantity * oi.unit_price)    AS total_revenue
    FROM order_items oi
    JOIN products p ON oi.product_id = p.product_id
    JOIN orders o   ON oi.order_id   = o.order_id
    WHERE o.status = 'Delivered'
    GROUP BY p.category, p.product_name
)
SELECT
    category,
    product_name,
    ROUND(total_revenue, 2)                                     AS revenue,
    RANK()       OVER (PARTITION BY category ORDER BY total_revenue DESC) AS rank_in_category,
    DENSE_RANK() OVER (ORDER BY total_revenue DESC)             AS overall_rank,
    ROUND(
        total_revenue / SUM(total_revenue) OVER (PARTITION BY category) * 100
    , 1)                                                        AS pct_of_category_revenue
FROM product_revenue
ORDER BY category, rank_in_category;

/*
Key insight: Identify the star product in each category.
Focus marketing spend on rank 1 products per category.
*/


-- ────────────────────────────────────────────────────────────
-- Q17: Running total revenue (cumulative)
-- Concepts: SUM() OVER with ORDER BY (running window)
-- ────────────────────────────────────────────────────────────
WITH daily_revenue AS (
    SELECT
        o.order_date,
        ROUND(SUM(oi.quantity * oi.unit_price *
              (1 - o.discount_pct / 100.0)), 2)     AS daily_revenue
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.status = 'Delivered'
    GROUP BY o.order_date
)
SELECT
    order_date,
    daily_revenue,
    ROUND(SUM(daily_revenue) OVER (ORDER BY order_date), 2)     AS cumulative_revenue,
    ROUND(AVG(daily_revenue) OVER (
        ORDER BY order_date
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ), 2)                                                        AS rolling_7day_avg
FROM daily_revenue
ORDER BY order_date;

/*
Key insight: Cumulative revenue shows overall trajectory.
7-day rolling average smooths out daily noise to reveal trend.
*/


-- ────────────────────────────────────────────────────────────
-- Q18: RFM Analysis — Recency, Frequency, Monetary
-- Concepts: Multiple CTEs, NTILE(), composite scoring
-- This is a classic data analyst technique used in marketing
-- ────────────────────────────────────────────────────────────
WITH customer_rfm AS (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name          AS customer_name,
        c.country,
        c.loyalty_tier,
        -- Recency: days since last order (lower = better)
        JULIANDAY('now') - JULIANDAY(MAX(o.order_date))    AS recency_days,
        -- Frequency: number of orders
        COUNT(DISTINCT o.order_id)                          AS frequency,
        -- Monetary: total revenue
        SUM(oi.quantity * oi.unit_price *
            (1 - o.discount_pct / 100.0))                   AS monetary
    FROM customers c
    JOIN orders o     ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id  = oi.order_id
    WHERE o.status = 'Delivered'
    GROUP BY c.customer_id, customer_name, c.country, c.loyalty_tier
),
rfm_scores AS (
    SELECT
        *,
        -- Score 1-4 (4 = best for frequency and monetary, 1 = best recency)
        NTILE(4) OVER (ORDER BY recency_days DESC)  AS r_score,  -- lower days = higher score
        NTILE(4) OVER (ORDER BY frequency ASC)      AS f_score,
        NTILE(4) OVER (ORDER BY monetary ASC)       AS m_score
    FROM customer_rfm
)
SELECT
    customer_id,
    customer_name,
    country,
    loyalty_tier,
    ROUND(recency_days, 0)          AS days_since_last_order,
    frequency                       AS total_orders,
    ROUND(monetary, 2)              AS total_spent,
    r_score,
    f_score,
    m_score,
    r_score + f_score + m_score     AS rfm_total_score,
    CASE
        WHEN r_score = 4 AND f_score >= 3 AND m_score >= 3 THEN '⭐ Champion'
        WHEN r_score >= 3 AND f_score >= 3                 THEN '💛 Loyal Customer'
        WHEN r_score >= 3 AND f_score = 1                  THEN '🆕 New Customer'
        WHEN r_score = 1 AND f_score >= 3                  THEN '⚠️ At Risk'
        WHEN r_score = 1 AND f_score = 1                   THEN '❌ Lost Customer'
        ELSE                                                    '📈 Potential Loyalist'
    END AS rfm_segment
FROM rfm_scores
ORDER BY rfm_total_score DESC;

/*
RFM Segmentation Explanation:
- Champion:          Bought recently, buy often, spend the most
- Loyal Customer:    Buy regularly, responsive to promotions
- New Customer:      Bought recently but not often yet — nurture them
- At Risk:           Bought often but not recently — re-engagement needed
- Lost Customer:     Lowest recency AND frequency — difficult to recover

Action plan:
Champion      → Reward with VIP offers, ask for reviews
Loyal         → Upsell higher-value products
New           → Onboarding emails, first repeat purchase incentive
At Risk       → Send personalised win-back campaign
Lost          → Aggressive discount or accept as churned
*/


-- ────────────────────────────────────────────────────────────
-- Q19: Cohort Analysis — Retention by signup year
-- Concepts: cohort building, conditional aggregation
-- ────────────────────────────────────────────────────────────
WITH customer_cohorts AS (
    SELECT
        c.customer_id,
        STRFTIME('%Y', c.signup_date)           AS signup_year,
        STRFTIME('%Y', o.order_date)            AS order_year
    FROM customers c
    LEFT JOIN orders o ON c.customer_id = o.customer_id
        AND o.status = 'Delivered'
),
cohort_data AS (
    SELECT
        signup_year,
        COUNT(DISTINCT customer_id)             AS cohort_size,
        COUNT(DISTINCT CASE WHEN order_year = signup_year        THEN customer_id END) AS ordered_year0,
        COUNT(DISTINCT CASE WHEN order_year = CAST(signup_year AS INT) + 1 THEN customer_id END) AS ordered_year1,
        COUNT(DISTINCT CASE WHEN order_year = CAST(signup_year AS INT) + 2 THEN customer_id END) AS ordered_year2
    FROM customer_cohorts
    GROUP BY signup_year
)
SELECT
    signup_year,
    cohort_size,
    ordered_year0,
    ROUND(ordered_year0 * 100.0 / cohort_size, 0)   AS pct_ordered_year0,
    ordered_year1,
    ROUND(ordered_year1 * 100.0 / cohort_size, 0)   AS pct_ordered_year1,
    ordered_year2,
    ROUND(ordered_year2 * 100.0 / cohort_size, 0)   AS pct_ordered_year2
FROM cohort_data
ORDER BY signup_year;

/*
Key insight: What % of customers who signed up in 2021 are still buying in 2024?
Declining retention across cohorts signals a product or satisfaction problem.
*/


-- ────────────────────────────────────────────────────────────
-- Q20: Inventory risk analysis
-- Concepts: calculated columns, conditional logic, business rules
-- ────────────────────────────────────────────────────────────
WITH sales_velocity AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category,
        p.stock_quantity,
        p.unit_price,
        p.cost_price,
        COALESCE(SUM(oi.quantity), 0)           AS total_sold,
        COALESCE(COUNT(DISTINCT o.order_id), 0) AS order_count,
        -- Average units sold per month
        COALESCE(
            SUM(oi.quantity) / 4.0, 0
        )                                       AS avg_monthly_units
    FROM products p
    LEFT JOIN order_items oi ON p.product_id = oi.product_id
    LEFT JOIN orders o       ON oi.order_id  = o.order_id
        AND o.status = 'Delivered'
    GROUP BY p.product_id, p.product_name, p.category,
             p.stock_quantity, p.unit_price, p.cost_price
)
SELECT
    product_id,
    product_name,
    category,
    stock_quantity,
    ROUND(avg_monthly_units, 1)             AS avg_monthly_sales,
    CASE
        WHEN avg_monthly_units = 0 THEN 999
        ELSE ROUND(stock_quantity / avg_monthly_units, 1)
    END                                     AS months_of_stock_remaining,
    ROUND(stock_quantity * cost_price, 2)   AS stock_value,
    CASE
        WHEN stock_quantity = 0                                         THEN '🔴 OUT OF STOCK'
        WHEN avg_monthly_units > 0
             AND stock_quantity / avg_monthly_units < 1                 THEN '🟠 CRITICAL — < 1 month'
        WHEN avg_monthly_units > 0
             AND stock_quantity / avg_monthly_units < 2                 THEN '🟡 LOW — reorder now'
        WHEN stock_quantity > avg_monthly_units * 6
             AND avg_monthly_units > 0                                  THEN '🔵 OVERSTOCKED'
        ELSE                                                                 '🟢 HEALTHY'
    END AS stock_status
FROM sales_velocity
ORDER BY
    CASE stock_status
        WHEN '🔴 OUT OF STOCK'      THEN 1
        WHEN '🟠 CRITICAL — < 1 month' THEN 2
        WHEN '🟡 LOW — reorder now' THEN 3
        WHEN '🔵 OVERSTOCKED'       THEN 4
        ELSE 5
    END;

/*
Key insight: Automatic inventory alert system.
Products marked CRITICAL need immediate reorder.
Products marked OVERSTOCKED are tying up working capital.
*/


-- ────────────────────────────────────────────────────────────
-- Q21: Executive KPI Dashboard Query
-- All key metrics in one query for the dashboard
-- ────────────────────────────────────────────────────────────
SELECT
    -- Revenue metrics
    ROUND(SUM(oi.quantity * oi.unit_price *
          (1 - o.discount_pct / 100.0)), 2)                         AS total_net_revenue,
    ROUND(SUM(oi.quantity * (oi.unit_price - p.cost_price)), 2)     AS total_gross_profit,
    ROUND(
        SUM(oi.quantity * (oi.unit_price - p.cost_price))
        / NULLIF(SUM(oi.quantity * oi.unit_price), 0) * 100
    , 1)                                                            AS overall_margin_pct,

    -- Order metrics
    COUNT(DISTINCT o.order_id)                                      AS total_orders,
    ROUND(SUM(oi.quantity * oi.unit_price) /
          COUNT(DISTINCT o.order_id), 2)                            AS avg_order_value,
    COUNT(DISTINCT o.customer_id)                                   AS active_customers,

    -- Product metrics
    SUM(oi.quantity)                                                AS total_units_sold,
    COUNT(DISTINCT oi.product_id)                                   AS unique_products_sold,

    -- Discount metrics
    ROUND(AVG(o.discount_pct), 1)                                   AS avg_discount_pct

FROM orders o
JOIN order_items oi ON o.order_id  = oi.order_id
JOIN products p     ON oi.product_id = p.product_id
WHERE o.status = 'Delivered';
