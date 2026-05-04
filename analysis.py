"""
SQL Analytics Project — Python Runner
Author: Ruban Buddha Kanmani Rajan
Description: Loads CSV data into SQLite, runs all SQL queries,
             exports results to Excel.
Run with: python analysis.py
"""

import sqlite3
import pandas as pd
import os
import warnings
warnings.filterwarnings("ignore")

DB_PATH    = "ecommerce_analytics.db"
OUTPUT_DIR = "reports"
os.makedirs(OUTPUT_DIR, exist_ok=True)


def connect():
    return sqlite3.connect(DB_PATH)


def setup_database():
    print("Setting up database...")
    conn = connect()
    tables = {
        "customers":   "data/customers.csv",
        "products":    "data/products.csv",
        "orders":      "data/orders.csv",
        "order_items": "data/order_items.csv",
    }
    for table, path in tables.items():
        df = pd.read_csv(path)
        df.to_sql(table, conn, if_exists="replace", index=False)
        print(f"  ✅ {table}: {len(df)} rows loaded")
    conn.close()
    print("Database ready.\n")


def run_query(sql, conn):
    return pd.read_sql_query(sql, conn)


def run_all_analysis():
    conn = connect()
    results = {}
    print("Running analyses...\n")

    print("1. Revenue by country")
    results["revenue_by_country"] = run_query("""
        SELECT c.country,
               COUNT(DISTINCT o.order_id) AS orders,
               ROUND(SUM(oi.quantity * oi.unit_price *
                     (1 - o.discount_pct / 100.0)), 2) AS net_revenue
        FROM customers c
        JOIN orders o ON c.customer_id = o.customer_id
        JOIN order_items oi ON o.order_id = oi.order_id
        WHERE o.status = 'Delivered'
        GROUP BY c.country ORDER BY net_revenue DESC
    """, conn)

    print("2. Revenue by category")
    results["revenue_by_category"] = run_query("""
        SELECT p.category,
               SUM(oi.quantity) AS units_sold,
               ROUND(SUM(oi.quantity * oi.unit_price *
                     (1 - o.discount_pct / 100.0)), 2) AS net_revenue,
               ROUND(SUM(oi.quantity * (oi.unit_price - p.cost_price))
                   / NULLIF(SUM(oi.quantity * oi.unit_price), 0) * 100, 1) AS margin_pct
        FROM products p
        JOIN order_items oi ON p.product_id = oi.product_id
        JOIN orders o ON oi.order_id = o.order_id
        WHERE o.status = 'Delivered'
        GROUP BY p.category ORDER BY net_revenue DESC
    """, conn)

    print("3. Monthly revenue trend")
    results["monthly_trend"] = run_query("""
        SELECT STRFTIME('%Y-%m', o.order_date) AS month,
               ROUND(SUM(oi.quantity * oi.unit_price *
                     (1 - o.discount_pct / 100.0)), 2) AS revenue,
               COUNT(DISTINCT o.order_id) AS orders
        FROM orders o
        JOIN order_items oi ON o.order_id = oi.order_id
        WHERE o.status = 'Delivered'
        GROUP BY month ORDER BY month
    """, conn)

    print("4. Customer loyalty tier analysis")
    results["loyalty_analysis"] = run_query("""
        SELECT c.loyalty_tier,
               COUNT(DISTINCT c.customer_id) AS customers,
               COUNT(DISTINCT o.order_id) AS orders,
               ROUND(SUM(oi.quantity * oi.unit_price *
                     (1 - o.discount_pct / 100.0)), 2) AS total_revenue,
               ROUND(SUM(oi.quantity * oi.unit_price *
                     (1 - o.discount_pct / 100.0))
                   / COUNT(DISTINCT c.customer_id), 2) AS revenue_per_customer
        FROM customers c
        JOIN orders o ON c.customer_id = o.customer_id
        JOIN order_items oi ON o.order_id = oi.order_id
        WHERE o.status = 'Delivered'
        GROUP BY c.loyalty_tier ORDER BY revenue_per_customer DESC
    """, conn)

    print("5. Top 10 products by revenue")
    results["top_products"] = run_query("""
        SELECT p.product_name, p.category,
               ROUND(SUM(oi.quantity * oi.unit_price *
                     (1 - o.discount_pct / 100.0)), 2) AS revenue,
               SUM(oi.quantity) AS units_sold
        FROM products p
        JOIN order_items oi ON p.product_id = oi.product_id
        JOIN orders o ON oi.order_id = o.order_id
        WHERE o.status = 'Delivered'
        GROUP BY p.product_name, p.category
        ORDER BY revenue DESC LIMIT 10
    """, conn)

    print("6. Order status breakdown")
    results["order_status"] = run_query(
        "SELECT status, COUNT(*) AS count FROM orders GROUP BY status", conn)

    print("7. RFM Analysis")
    results["rfm_analysis"] = run_query("""
        WITH rfm AS (
            SELECT c.customer_id,
                   c.first_name || ' ' || c.last_name AS customer_name,
                   c.country, c.loyalty_tier,
                   CAST(JULIANDAY('now') - JULIANDAY(MAX(o.order_date)) AS INTEGER) AS recency_days,
                   COUNT(DISTINCT o.order_id) AS frequency,
                   ROUND(SUM(oi.quantity * oi.unit_price *
                         (1 - o.discount_pct / 100.0)), 2) AS monetary
            FROM customers c
            JOIN orders o ON c.customer_id = o.customer_id
            JOIN order_items oi ON o.order_id = oi.order_id
            WHERE o.status = 'Delivered'
            GROUP BY c.customer_id, customer_name, c.country, c.loyalty_tier
        )
        SELECT *, CASE
            WHEN monetary >= 3000 AND frequency >= 4 THEN 'Champion'
            WHEN monetary >= 1500 AND frequency >= 3 THEN 'Loyal'
            WHEN frequency = 1                       THEN 'New Customer'
            WHEN recency_days > 60                   THEN 'At Risk'
            ELSE 'Potential Loyalist'
        END AS segment
        FROM rfm ORDER BY monetary DESC
    """, conn)

    print("8. Inventory risk")
    results["inventory_risk"] = run_query("""
        SELECT p.product_id, p.product_name, p.category,
               p.stock_quantity,
               COALESCE(SUM(oi.quantity), 0) AS total_sold,
               CASE
                   WHEN p.stock_quantity = 0 THEN 'OUT OF STOCK'
                   WHEN COALESCE(SUM(oi.quantity), 0) > p.stock_quantity * 2 THEN 'LOW STOCK'
                   ELSE 'OK'
               END AS stock_status
        FROM products p
        LEFT JOIN order_items oi ON p.product_id = oi.product_id
        LEFT JOIN orders o ON oi.order_id = o.order_id AND o.status = 'Delivered'
        GROUP BY p.product_id, p.product_name, p.category, p.stock_quantity
        ORDER BY total_sold DESC
    """, conn)

    conn.close()

    print("\nExporting to Excel...")
    excel_path = os.path.join(OUTPUT_DIR, "sql_analytics_results.xlsx")
    with pd.ExcelWriter(excel_path, engine="openpyxl") as writer:
        for sheet_name, df in results.items():
            df.to_excel(writer, sheet_name=sheet_name[:31], index=False)
    print(f"  ✅ Excel saved: {excel_path}")
    print(f"\n✅ Done! Open reports/sql_analytics_results.xlsx")
    print(f"   📊 {len(results)} analysis sheets ready for Power BI")


if __name__ == "__main__":
    setup_database()
    run_all_analysis()