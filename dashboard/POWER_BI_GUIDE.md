# Power BI Dashboard Guide
## SQL Analytics — E-Commerce Dashboard

### Step 1 — Import the data
1. Open Power BI Desktop
2. Click **Get Data → Text/CSV**
3. Import all four files from the `data/` folder:
   - customers.csv
   - products.csv
   - orders.csv
   - order_items.csv
4. Click **Transform Data** to open Power Query

### Step 2 — Set correct data types in Power Query
For each table, set these column types:

**customers:**
- customer_id → Whole Number
- signup_date → Date
- age → Whole Number

**orders:**
- order_date → Date
- discount_pct → Decimal Number
- delivery_days → Whole Number

**order_items:**
- quantity → Whole Number
- unit_price → Decimal Number

**products:**
- unit_price, cost_price → Decimal Number
- stock_quantity → Whole Number
- rating → Decimal Number

Click **Close & Apply**

---

### Step 3 — Create the data model (relationships)
Go to **Model view** (left sidebar) and create these relationships:

```
customers.customer_id  →  orders.customer_id    (1-to-many)
orders.order_id        →  order_items.order_id  (1-to-many)
products.product_id    →  order_items.product_id (1-to-many)
```

All relationships should be active with a single direction filter.

---

### Step 4 — Create DAX measures
In the **Data view**, create a new table called "Measures" and add:

```dax
Total Net Revenue =
SUMX(
    order_items,
    order_items[quantity] * order_items[unit_price]
    * (1 - RELATED(orders[discount_pct]) / 100)
)

Total Gross Revenue =
SUMX(order_items, order_items[quantity] * order_items[unit_price])

Total Orders = DISTINCTCOUNT(orders[order_id])

Avg Order Value = DIVIDE([Total Net Revenue], [Total Orders])

Total Units Sold = SUM(order_items[quantity])

Gross Profit =
SUMX(
    order_items,
    order_items[quantity] * (order_items[unit_price] - RELATED(products[cost_price]))
)

Profit Margin % =
DIVIDE([Gross Profit], [Total Gross Revenue]) * 100

Delivery Rate % =
DIVIDE(
    CALCULATE(COUNTROWS(orders), orders[status] = "Delivered"),
    COUNTROWS(orders)
) * 100

Active Customers = DISTINCTCOUNT(orders[customer_id])
```

---

### Step 5 — Build the dashboard (4 pages)

#### Page 1: Executive Overview
Add these visuals:
- **KPI Cards (top row):** Total Revenue · Total Orders · Avg Order Value · Profit Margin %
- **Line chart:** Monthly revenue trend (X: order_date month, Y: Total Net Revenue)
- **Bar chart:** Revenue by Country (sorted descending)
- **Donut chart:** Order status breakdown
- **Slicer:** Date range (order_date)

#### Page 2: Product Performance
- **Bar chart:** Top 10 products by revenue
- **Matrix table:** Category · Revenue · Units Sold · Margin % · Avg Rating
- **Scatter plot:** Unit Price vs Profit Margin (one dot per product)
- **Bar chart:** Stock quantity by category (inventory overview)
- **Slicer:** Category filter

#### Page 3: Customer Analysis
- **Bar chart:** Revenue by loyalty tier
- **KPI Cards:** Avg order value per tier
- **Map visual:** Customer distribution by country (requires Bing Maps)
- **Table:** Top 10 customers by revenue (customer name, country, tier, revenue, orders)
- **Bar chart:** New customers by signup year
- **Slicer:** Loyalty tier filter

#### Page 4: Operations
- **KPI Card:** Delivery Rate %
- **Bar chart:** Avg delivery days by country
- **Table:** Orders with long delivery times (delivery_days > 7)
- **Bar chart:** Discount % usage by customer (who gets the most discounts)
- **Line chart:** Daily orders trend

---

### Step 6 — Formatting tips
- Set theme: View → Themes → choose "Executive" or "Accessible default"
- Add company/project name in text box at top of each page
- Use conditional formatting on tables: red for high return rates, green for high margins
- Add page navigation buttons: Insert → Buttons → Navigator
- Set cross-filtering: click a country bar → all visuals filter to that country

---

### Step 7 — Publish (optional)
1. Click **Publish** → sign in with Microsoft account (free)
2. Your dashboard is now at app.powerbi.com
3. Share the link — paste it on your LinkedIn and portfolio
