"""
Tests for SQL Analytics Project
Run with: python -m pytest tests/ -v
"""

import pytest
import sqlite3
import pandas as pd
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))


@pytest.fixture(scope="module")
def conn():
    """Create in-memory test database with sample data."""
    c = sqlite3.connect(":memory:")

    # Create tables
    c.executescript("""
        CREATE TABLE customers (
            customer_id INTEGER PRIMARY KEY,
            first_name  TEXT, last_name TEXT,
            email TEXT, country TEXT, city TEXT,
            age INTEGER, gender TEXT,
            signup_date TEXT, loyalty_tier TEXT
        );
        CREATE TABLE products (
            product_id TEXT PRIMARY KEY,
            product_name TEXT, category TEXT, subcategory TEXT,
            unit_price REAL, cost_price REAL,
            supplier_country TEXT, stock_quantity INTEGER, rating REAL
        );
        CREATE TABLE orders (
            order_id TEXT PRIMARY KEY,
            customer_id INTEGER, order_date TEXT,
            status TEXT, shipping_country TEXT, shipping_city TEXT,
            delivery_days INTEGER, discount_pct REAL
        );
        CREATE TABLE order_items (
            item_id TEXT PRIMARY KEY,
            order_id TEXT, product_id TEXT,
            quantity INTEGER, unit_price REAL
        );
    """)

    # Insert test data
    c.executescript("""
        INSERT INTO customers VALUES
            (1,'Alice','Smith','a@a.com','Germany','Berlin',30,'Female','2022-01-01','Gold'),
            (2,'Bob','Jones','b@b.com','UK','London',40,'Male','2021-06-15','Platinum'),
            (3,'Clara','Müller','c@c.com','Germany','Munich',25,'Female','2023-03-10','Bronze');

        INSERT INTO products VALUES
            ('P001','Laptop','Electronics','Laptops',1299.99,780.00,'China',10,4.5),
            ('P002','Mouse','Electronics','Accessories',45.99,18.00,'China',100,4.2),
            ('P003','Chair','Furniture','Chairs',349.99,175.00,'Germany',20,4.7),
            ('P004','Course','Digital','Online Courses',199.99,0.00,'USA',999,4.9);

        INSERT INTO orders VALUES
            ('O001',1,'2024-01-10','Delivered','Germany','Berlin',3,10),
            ('O002',2,'2024-01-15','Delivered','UK','London',2,0),
            ('O003',1,'2024-02-20','Delivered','Germany','Berlin',3,5),
            ('O004',3,'2024-03-01','Returned','Germany','Munich',5,0),
            ('O005',2,'2024-03-10','Delivered','UK','London',2,15);

        INSERT INTO order_items VALUES
            ('I001','O001','P001',1,1299.99),
            ('I002','O001','P002',2,45.99),
            ('I003','O002','P003',1,349.99),
            ('I004','O002','P004',1,199.99),
            ('I005','O003','P001',1,1299.99),
            ('I006','O004','P002',1,45.99),
            ('I007','O005','P004',2,199.99);
    """)

    yield c
    c.close()


def q(conn, sql):
    return pd.read_sql_query(sql, conn)


class TestBasicQueries:

    def test_customer_count_by_country(self, conn):
        df = q(conn, "SELECT country, COUNT(*) AS n FROM customers GROUP BY country")
        germany = df[df["country"] == "Germany"]["n"].values[0]
        assert germany == 2

    def test_all_loyalty_tiers_present(self, conn):
        df = q(conn, "SELECT DISTINCT loyalty_tier FROM customers")
        tiers = set(df["loyalty_tier"])
        assert "Gold" in tiers
        assert "Platinum" in tiers
        assert "Bronze" in tiers

    def test_product_categories(self, conn):
        df = q(conn, "SELECT DISTINCT category FROM products ORDER BY category")
        cats = df["category"].tolist()
        assert "Electronics" in cats
        assert "Digital" in cats
        assert "Furniture" in cats

    def test_order_status_values(self, conn):
        df = q(conn, "SELECT DISTINCT status FROM orders")
        statuses = set(df["status"])
        assert "Delivered" in statuses
        assert "Returned" in statuses

    def test_delivered_orders_count(self, conn):
        df = q(conn, "SELECT COUNT(*) AS n FROM orders WHERE status = 'Delivered'")
        assert df["n"].values[0] == 4

    def test_monthly_order_count(self, conn):
        df = q(conn, """
            SELECT STRFTIME('%Y-%m', order_date) AS month, COUNT(*) AS n
            FROM orders GROUP BY month ORDER BY month
        """)
        assert len(df) == 3  # Jan, Feb, Mar 2024

    def test_avg_delivery_days(self, conn):
        df = q(conn, """
            SELECT ROUND(AVG(delivery_days), 1) AS avg_days
            FROM orders WHERE status = 'Delivered'
        """)
        assert df["avg_days"].values[0] > 0


class TestJoinsAndAggregations:

    def test_revenue_by_customer(self, conn):
        df = q(conn, """
            SELECT c.customer_id,
                   SUM(oi.quantity * oi.unit_price) AS gross_rev
            FROM customers c
            JOIN orders o ON c.customer_id = o.customer_id
            JOIN order_items oi ON o.order_id = oi.order_id
            WHERE o.status = 'Delivered'
            GROUP BY c.customer_id
            ORDER BY gross_rev DESC
        """)
        assert len(df) > 0
        assert df["gross_rev"].iloc[0] > 0

    def test_top_customer_is_highest_spender(self, conn):
        df = q(conn, """
            SELECT c.customer_id,
                   SUM(oi.quantity * oi.unit_price) AS rev
            FROM customers c
            JOIN orders o ON c.customer_id = o.customer_id
            JOIN order_items oi ON o.order_id = oi.order_id
            WHERE o.status = 'Delivered'
            GROUP BY c.customer_id
            ORDER BY rev DESC
        """)
        # Customer 1 (Alice) has 2 delivered orders with Laptop each time
        assert df.iloc[0]["customer_id"] == 1

    def test_product_revenue(self, conn):
        df = q(conn, """
            SELECT p.product_name,
                   SUM(oi.quantity * oi.unit_price) AS rev
            FROM products p
            JOIN order_items oi ON p.product_id = oi.product_id
            JOIN orders o ON oi.order_id = o.order_id
            WHERE o.status = 'Delivered'
            GROUP BY p.product_name
            ORDER BY rev DESC
        """)
        assert df.iloc[0]["product_name"] == "Laptop"

    def test_profit_margin_digital(self, conn):
        df = q(conn, """
            SELECT p.category,
                   ROUND(SUM(oi.quantity * (oi.unit_price - p.cost_price))
                       / SUM(oi.quantity * oi.unit_price) * 100, 1) AS margin
            FROM products p
            JOIN order_items oi ON p.product_id = oi.product_id
            JOIN orders o ON oi.order_id = o.order_id
            WHERE o.status = 'Delivered'
            GROUP BY p.category
        """)
        digital = df[df["category"] == "Digital"]["margin"]
        if len(digital) > 0:
            assert digital.values[0] == 100.0  # zero cost = 100% margin

    def test_discount_reduces_revenue(self, conn):
        df = q(conn, """
            SELECT
                SUM(oi.quantity * oi.unit_price) AS gross,
                SUM(oi.quantity * oi.unit_price * (1 - o.discount_pct / 100.0)) AS net
            FROM orders o
            JOIN order_items oi ON o.order_id = oi.order_id
            WHERE o.status = 'Delivered'
        """)
        assert df["net"].values[0] < df["gross"].values[0]

    def test_left_join_includes_all_customers(self, conn):
        df = q(conn, """
            SELECT c.customer_id, COUNT(o.order_id) AS order_count
            FROM customers c
            LEFT JOIN orders o ON c.customer_id = o.customer_id
            GROUP BY c.customer_id
        """)
        assert len(df) == 3  # all 3 customers returned


class TestWindowFunctions:

    def test_running_total_increases(self, conn):
        df = q(conn, """
            WITH daily AS (
                SELECT order_date,
                       SUM(quantity * unit_price) AS daily_rev
                FROM orders o JOIN order_items oi ON o.order_id = oi.order_id
                WHERE o.status = 'Delivered'
                GROUP BY order_date
            )
            SELECT order_date,
                   SUM(daily_rev) OVER (ORDER BY order_date) AS running_total
            FROM daily ORDER BY order_date
        """)
        totals = df["running_total"].tolist()
        assert totals == sorted(totals)  # must be non-decreasing

    def test_rank_within_category(self, conn):
        df = q(conn, """
            WITH rev AS (
                SELECT p.category, p.product_name,
                       SUM(oi.quantity * oi.unit_price) AS revenue
                FROM products p
                JOIN order_items oi ON p.product_id = oi.product_id
                JOIN orders o ON oi.order_id = o.order_id
                WHERE o.status = 'Delivered'
                GROUP BY p.category, p.product_name
            )
            SELECT category, product_name, revenue,
                   RANK() OVER (PARTITION BY category ORDER BY revenue DESC) AS rnk
            FROM rev
        """)
        # Minimum rank within each category should be 1
        assert df["rnk"].min() == 1


class TestDataIntegrity:

    def test_no_negative_prices(self, conn):
        df = q(conn, "SELECT * FROM products WHERE unit_price < 0")
        assert len(df) == 0

    def test_no_negative_quantities(self, conn):
        df = q(conn, "SELECT * FROM order_items WHERE quantity <= 0")
        assert len(df) == 0

    def test_all_orders_have_items(self, conn):
        df = q(conn, """
            SELECT o.order_id FROM orders o
            LEFT JOIN order_items oi ON o.order_id = oi.order_id
            WHERE oi.item_id IS NULL
        """)
        assert len(df) == 0

    def test_order_items_reference_valid_orders(self, conn):
        df = q(conn, """
            SELECT oi.* FROM order_items oi
            LEFT JOIN orders o ON oi.order_id = o.order_id
            WHERE o.order_id IS NULL
        """)
        assert len(df) == 0

    def test_customer_ages_valid(self, conn):
        df = q(conn, "SELECT * FROM customers WHERE age < 18 OR age > 100")
        assert len(df) == 0

    def test_ratings_within_range(self, conn):
        df = q(conn, "SELECT * FROM products WHERE rating < 0 OR rating > 5")
        assert len(df) == 0


if __name__ == "__main__":
    pytest.main([__file__, "-v"])
