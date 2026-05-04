# SQL Analytics Project — E-Commerce Business Intelligence

End-to-end SQL analytics project answering real business questions using a synthetic e-commerce dataset. Covers 21 queries across 3 difficulty levels — from basic aggregations to window functions, RFM analysis, and cohort retention.

![SQL](https://img.shields.io/badge/SQL-SQLite%20%7C%20PostgreSQL%20%7C%20MySQL-blue)
![Python](https://img.shields.io/badge/Python-3.10+-blue?logo=python)
![Power BI](https://img.shields.io/badge/Power%20BI-Dashboard-yellow?logo=powerbi)
![License](https://img.shields.io/badge/License-MIT-lightgrey)

---

## Business Questions Answered

| # | Question | SQL Concept |
|---|---|---|
| 1 | Which countries generate the most customers? | GROUP BY, COUNT |
| 2 | How are customers distributed across loyalty tiers? | GROUP BY, AVG |
| 3 | What is the price range and stock level per category? | GROUP BY, MIN/MAX |
| 4 | What percentage of orders are delivered vs returned? | Conditional aggregation |
| 5 | Is monthly order volume growing? | Date functions, GROUP BY |
| 6 | Which products sell the most units? | JOIN, SUM |
| 7 | Where are delivery delays happening? | JOIN, AVG with filter |
| 8 | How has customer acquisition grown year over year? | Date extraction |
| 9 | Which customers generate the most revenue? | Multi-table JOIN |
| 10 | Which products have the highest profit margin? | Calculated columns |
| 11 | What is the month-over-month revenue growth rate? | CTE + LAG window function |
| 12 | How do we segment customers by purchase behaviour? | CTE + CASE WHEN |
| 13 | Which products are frequently bought together? | Self JOIN |
| 14 | How does AOV differ by loyalty tier? | JOIN + DIVIDE |
| 15 | Which categories have the highest return rates? | Conditional aggregation |
| 16 | Rank products by revenue within each category | RANK(), PARTITION BY |
| 17 | What does the cumulative revenue look like? | Running SUM, rolling avg |
| 18 | RFM Analysis — who are our best customers? | NTILE(), multiple CTEs |
| 19 | Cohort analysis — what is customer retention? | Cohort building |
| 20 | Which products are at inventory risk? | Business logic + CASE |
| 21 | Executive KPI dashboard query | Multi-metric aggregation |

---

## Project Structure

```
sql-analytics-project/
├── data/
│   ├── customers.csv        # 20 customers across 10 countries
│   ├── products.csv         # 20 products across 7 categories
│   ├── orders.csv           # 60 orders Jan–Apr 2024
│   └── order_items.csv      # 90 line items
├── queries/
│   ├── 01_setup_database.sql     # Create tables
│   ├── basic/
│   │   └── 02_basic_queries.sql  # Q1–Q8: SELECT, GROUP BY, JOIN
│   ├── intermediate/
│   │   └── 03_intermediate_queries.sql  # Q9–Q15: CTEs, subqueries
│   └── advanced/
│       └── 04_advanced_queries.sql      # Q16–Q21: Window functions, RFM
├── analysis.py              # Python: runs all queries, exports Excel + charts
├── tests/
│   └── test_queries.py      # 25+ unit tests using in-memory SQLite
├── dashboard/
│   └── POWER_BI_GUIDE.md    # Step-by-step Power BI dashboard instructions
├── reports/                 # Auto-generated: charts + Excel (git-ignored)
├── requirements.txt
└── README.md
```

---

## Quick Start

### Option A — Run SQL queries directly (no Python needed)

1. Download [DB Browser for SQLite](https://sqlitebrowser.org/) (free)
2. Create a new database: File → New Database → `ecommerce.db`
3. Import CSV files: File → Import → Table from CSV (import all 4 files)
4. Open query files from `queries/` and run them one by one

### Option B — Run Python analysis (generates charts + Excel)

```bash
git clone https://github.com/rubanbuddha/sql-analytics-project.git
cd sql-analytics-project

python -m venv venv
venv\Scripts\activate          # Windows
# source venv/bin/activate     # Mac/Linux

pip install -r requirements.txt --prefer-binary
python analysis.py
```

Results appear in `reports/`:
- `sql_analytics_results.xlsx` — 6 sheets with all query results
- `charts/` — 6 publication-quality charts

### Run tests

```bash
python -m pytest tests/ -v
```

---

## Key Insights from the Data

**Revenue:** Germany is the #1 market by both customers and revenue. Electronics drive the highest gross revenue but Digital products (courses) have 100% profit margin.

**Customers:** Platinum tier customers generate 3× more revenue per customer than Bronze. RFM analysis identifies Champions (high recency + frequency + monetary) who need VIP treatment.

**Operations:** International orders (Japan, UAE, Nigeria) take 2–3× longer to deliver. Domestic German orders average 2–3 days.

**Products:** Laptop Pro 15 is the single highest-revenue product. Online courses have the best margin profile. Some products are critically understocked based on sales velocity.

---

## SQL Concepts Demonstrated

**Basic:** SELECT, WHERE, ORDER BY, GROUP BY, COUNT, SUM, AVG, MIN, MAX, LIMIT, DISTINCT

**Intermediate:** INNER JOIN, LEFT JOIN, self JOIN, subqueries, CTEs (WITH clause), CASE WHEN, NULLIF, COALESCE, date functions, calculated columns

**Advanced:** Window functions (ROW_NUMBER, RANK, DENSE_RANK, NTILE, LAG, SUM OVER, AVG OVER), PARTITION BY, ROWS BETWEEN, running totals, moving averages, RFM analysis, cohort analysis

---

## Author

Ruban Buddha Kanmani Rajan
rubann1707@gmail.com | linkedin.com/in/rubanbuddha
