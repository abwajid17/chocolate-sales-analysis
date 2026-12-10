# 🍫 Chocolate Sales Analysis | MySQL + Power BI

End-to-end analysis of a chocolate retail chain: 498,500 orders, 6 countries, 100 stores and 200 products (Jan 2023 to Dec 2024). **MySQL** is used for the data audit and 12 business questions, and **Power BI** turns the findings into an interactive dashboard with insights and recommendations.

**Tools:** MySQL (CTEs, window functions, joins, CASE logic, date functions) · Power BI (Power Query, data modeling, DAX, dashboards)

**Dashboard:** [ADD LINK or screenshot after publishing]

### Project workflow

1. **Data audit and cleaning (MySQL):** check duplicates, missing values, ranges and invalid values; convert date columns; add `day_name`.
2. **Business analysis (MySQL):** answer 12 business questions on KPIs, discounts, products, growth, stores, geography and customers.
3. **Dashboard (Power BI):** model the five tables and visualise the key metrics.
4. **Insights and recommendations:** summarise what the data says and what the business should do.

---

## Table of Contents

1. [Scope of the Analysis](#1-scope-of-the-analysis)
2. [Business Problem](#2-business-problem)
3. [Business Objective](#3-business-objective)
4. [Data Dictionary](#4-data-dictionary)
5. [Data Audit and Quality Findings](#5-data-audit-and-quality-findings)
6. [Business Questions Solved (SQL)](#6-business-questions-solved-sql)
7. [Power BI Dashboard](#7-power-bi-dashboard)
8. [Insights](#8-insights)
9. [Recommendations](#9-recommendations)
10. [Limitations](#10-limitations)

---

## 1. Scope of the Analysis

All numbers in this README are computed on the data loaded into MySQL:

- **498,500 rows** of `sales` (the first part of the 1,000,000-row file)
- **49,000 rows** of `customers` (of 50,000)
- Full `products` (200), `stores` (100) and `calendar` (731 days) tables

Why totals differ slightly between queries:

- Sales-only queries (Q1, Q2, Q4, Q5, Q6, Q8, Q9) use all 498,500 orders.
- Customer queries (Q10 to Q12) use an inner join, so they cover 488,483 orders (98.0% of orders and revenue) from 48,998 customers. The remaining 10,017 orders belong to customers C049001 to C050000, which were not imported.
- Product queries (Q3, Q7) cover 493,648 orders (99.0%), because 4,852 orders reference product IDs that do not exist in `products`.

---

## 2. Business Problem

The company sells 200 chocolate products from 6 brands through 100 stores in 6 countries and 4 formats (Airport, Mall, Online, Retail). Over two years it generated about 12.7M in revenue and 5.1M in profit, but revenue was flat in 2024 (down 0.27% on 2023). Management does not have a clear view of:

1. Where revenue and profit really come from (products, brands, stores, countries, customers).
2. Whether the 37.6% of orders sold on discount are buying growth or just giving margin away.
3. Whether the loyalty program changes customer behaviour.
4. Which customers are active, which are slipping away, and what they are worth.
5. Whether there is a seasonal or weekday pattern that should drive planning.

Without these answers, pricing, assortment, store and marketing decisions rely on instinct while growth is stalling.

## 3. Business Objective

Use SQL to turn raw sales, customer, product, store and calendar tables into decision-ready metrics, and recommend actions that grow profit in 2025.

- Build an executive KPI scorecard (revenue, cost, profit, margin, units, orders, AOV).
- Measure how discount depth affects order value and profitability.
- Classify products and brands by revenue and margin contribution (portfolio and Pareto analysis).
- Track month-over-month and year-over-year growth and test for seasonality.
- Benchmark store formats, countries, cities and individual stores.
- Compare loyalty members with non-members and profile customers by age and gender.
- Segment customers with RFM to prioritise retention and win-back.

---

## 4. Data Dictionary

**Relationships**

- `sales.product_id` → `products.product_id`
- `sales.store_id` → `stores.store_id`
- `sales.customer_id` → `customers.customer_id`
- `sales.order_date` → `calendar.date`

Each `sales` row is one order line (one product per order) and `order_id` is unique, so row count equals order count.

### `sales` (fact table, 498,500 rows loaded)

| Column | Suggested MySQL type | Description |
|---|---|---|
| order_id | VARCHAR(11) | Unique order identifier, e.g. 0RD00000001 (primary key) |
| order_date | DATE | Date of purchase, 2023-01-01 to 2024-12-31 (converted from text with `ALTER TABLE`) |
| product_id | VARCHAR(5) | Product sold (foreign key to products) |
| store_id | VARCHAR(4) | Store or channel where the order was placed (foreign key to stores) |
| customer_id | VARCHAR(7) | Buyer (foreign key to customers) |
| quantity | INT | Units in the order, 1 to 5 |
| unit_price | DECIMAL(6,2) | List price per unit before discount, 3.00 to 15.00 |
| discount | DECIMAL(3,2) | Discount rate as a fraction; only 0, 0.10, 0.15 and 0.20 occur |
| revenue | DECIMAL(10,2) | Net sales = quantity × unit_price × (1 − discount), verified to rounding |
| cost | DECIMAL(10,2) | Cost of goods for the order |
| profit | DECIMAL(10,2) | revenue − cost, verified to rounding |

Currency is not stated in the source files, so all values are treated as a single unspecified currency.

### `customers` (49,000 rows loaded)

| Column | Suggested MySQL type | Description |
|---|---|---|
| customer_id | VARCHAR(7) | Unique customer ID, C000001 to C050000 (primary key) |
| age | INT | Customer age, 18 to 70 |
| gender | VARCHAR(10) | Male or Female |
| loyalty_member | TINYINT | 1 = loyalty program member, 0 = non-member |
| join_date | DATE | Date the customer joined (see data quality notes) |

### `products` (200 rows)

| Column | Suggested MySQL type | Description |
|---|---|---|
| product_id | VARCHAR(5) | Unique product ID, P0001 to P0200 (primary key) |
| product_name | VARCHAR(50) | Display name, e.g. Dark Chocolate 70% |
| brand | VARCHAR(20) | Cadbury, Ferrero, Lindt, Mars, Godiva, Hershey |
| category | VARCHAR(20) | Praline, White, Dark, Truffle, Milk |
| cocoa_percent | INT | Cocoa content: 50, 60, 70, 80 or 90 |
| weight_g | INT | Pack weight in grams: 50, 80, 100, 120 or 200 |

### `stores` (100 rows)

| Column | Suggested MySQL type | Description |
|---|---|---|
| store_id | VARCHAR(4) | Unique store ID, S001 to S100 (primary key) |
| store_name | VARCHAR(30) | Store name, e.g. Chocolate Store 1 |
| city | VARCHAR(30) | Toronto, Paris, London, New York, Sydney, Melbourne, Berlin |
| country | VARCHAR(20) | Canada, UK, France, USA, Australia, Germany |
| store_type | VARCHAR(15) | Airport (30 stores), Mall (26), Online (25), Retail (19) |

### `calendar` (731 rows)

| Column | Suggested MySQL type | Description |
|---|---|---|
| date | DATE | Calendar date, 2023-01-01 to 2024-12-31 (primary key) |
| year | INT | Calendar year |
| month | INT | Month number, 1 to 12 |
| day | INT | Day of month |
| week | INT | Week number as supplied (ISO-style, so 1 Jan 2023 is week 52) |
| day_of_week | INT | 0 = Monday to 6 = Sunday |
| day_name | VARCHAR(15) | Added in the script with `DAYNAME(date)` |

---

## 5. Data Audit and Quality Findings

The audit section of `chocolate_sales.sql` checks row counts, duplicates, missing values, ranges and invalid values.

- **No duplicate order IDs or missing values** in `sales`; no invalid quantity, price or discount rows.
- **Orphan product IDs:** 4,852 orders (0.97%) use product IDs P0000 and P0201, which are not in `products`. An inner join drops them from Q3 and Q7.
- **Inconsistent store geography:** every city appears under several countries (Toronto is listed under all 6 countries), so city and country do not form a reliable hierarchy.
- **Unreliable `join_date`:** 43.8% of matched orders happen before the customer's join date, and join dates run to March 2026. Tenure analysis is avoided.
- **Conflicting product attributes:** the chocolate type in `product_name` does not always match `category` (P0001 is White Chocolate 80% but categorised as Truffle).
- **Cost behaves like a share of net revenue** (50% to 70% of revenue regardless of discount), which is why margin barely moves across groups.

---

## 6. Business Questions Solved (SQL)

| # | Business question | SQL techniques |
|---|---|---|
| Q1 | Executive KPI scorecard | Aggregates |
| Q2 | Discount tier erosion and profitability | CTE, CASE |
| Q3 | High-revenue low-margin vs high-profit SKUs | CTE, `PERCENT_RANK()` |
| Q4 | Month-over-month and year-over-year growth | `LAG()`, running totals |
| Q5 | Weekly seasonality and margin shift | CTE, window average |
| Q6 | Weekday vs weekend behaviour | Joins, CASE |
| Q7 | Pareto 80/20 profit by brand and category | Cumulative window sum |
| Q8 | Store format efficiency | Joins, aggregates |
| Q9 | Top country, city and top 3 stores per country | `DENSE_RANK()` |
| Q10 | Loyalty members vs non-members | CTE, customer-level aggregates |
| Q11 | Revenue by age bracket and gender | CASE, joins |
| Q12 | RFM customer segmentation | `NTILE()`, `DATEDIFF()` |

---

## 7. Power BI Dashboard

> 🚧 **Update this section after you finish the dashboard.** Replace everything in [square brackets] and edit the pages to match what you actually built.

![Dashboard overview](images/dashboard_overview.png)

**Data source:** the same five tables used in SQL (`sales`, `customers`, `products`, `stores`, `calendar`) [confirm whether you loaded the same 498,500 / 49,000-row sample].

**Data model:** star schema with `sales` as the fact table and four dimension tables.

| Relationship | Type |
|---|---|
| `products[product_id]` → `sales[product_id]` | One to many |
| `stores[store_id]` → `sales[store_id]` | One to many |
| `customers[customer_id]` → `sales[customer_id]` | One to many |
| `calendar[date]` → `sales[order_date]` | One to many |

**Dashboard pages** [edit to match your final report]

| Page | What it shows | Related SQL question |
|---|---|---|
| Executive Overview | Revenue, cost, profit, margin, orders, AOV, monthly trend and YoY growth | Q1, Q4 |
| Product and Discount Analysis | Discount tiers, category and brand performance, Pareto view | Q2, Q3, Q7 |
| Store and Geography | Store format and country performance, top stores | Q8, Q9 |
| Customer Analysis | Loyalty vs non-members, age and gender, RFM segments | Q10, Q11, Q12 |

**Key DAX measures** [add the measures you create]

```DAX
Total Revenue = SUM(sales[revenue])
Total Profit  = SUM(sales[profit])
Profit Margin % = DIVIDE([Total Profit], [Total Revenue])
AOV = DIVIDE([Total Revenue], DISTINCTCOUNT(sales[order_id]))
```

---

## 8. Insights

### Headline findings

- The business is profitable but flat: **12.70M revenue, 5.08M profit, 40.01% margin**, and 2024 revenue is down 0.27% on 2023.
- Margin is about 40% everywhere: every discount tier, brand, category, store format, country and customer segment lands between 39.7% and 40.4%. Revenue differences come from how many products, stores or customers sit in a group, not from performance per unit.
- Discounts reduce order value without lifting volume.
- The loyalty program shows no measurable effect.
- The biggest opportunity is the customer base: **60.8% of customers fall in At Risk or Churned.**

### Q1: Executive KPI scorecard

| Metric | Value |
|---|---|
| Total revenue | 12,700,683.84 |
| Total cost | 7,619,074.18 |
| Total profit | 5,081,604.64 |
| Profit margin | 40.01% |
| Units sold | 1,494,776 |
| Orders | 498,500 |
| Average order value | 25.48 |

### Q2: Discount tiers

| Tier | Orders | Revenue | AOV | Margin |
|---|---|---|---|---|
| No discount | 311,295 | 8,404,823 | 27.00 | 40.02% |
| 1% to 10% | 62,441 | 1,515,032 | 24.26 | 40.00% |
| 11% to 20% | 124,764 | 2,780,829 | 22.29 | 40.00% |

- The Heavy Discount tier (above 20%) is empty because the maximum discount is 20%. There are zero loss-making orders. The 11% to 20% tier holds only 15% and 20% discounts.
- 37.6% of orders are discounted, giving away about 757,673, which is 5.6% of gross sales (13.46M).
- Average quantity is 3.0 in every tier, so discounts did not make customers buy more. AOV falls about 17% from the no-discount tier to the 11% to 20% tier.
- Margin stays flat only because the dataset's cost falls along with the price (60% of list price with no discount, 48% at 20% off). In a real business unit cost does not drop when you discount, so the true profit effect would be worse. Illustration: if cost stayed fixed, the 20% tier margin would be roughly 25%, not 40%.

### Q3: Product portfolio (200 SKUs)

- Classification: 13 Star SKUs, 21 Discount-Driven Volume Traps, 19 Hidden Gems, 147 Standard SKUs.
- SKU margins range only from 39.71% to 40.39%, so these labels separate very small differences. Treat the classification as a method demonstration rather than proof of real winners and losers.
- Category revenue follows assortment size: Praline 26.4% (53 SKUs), White 24.2% (48), Dark 20.9% (42), Truffle 15.5% (31), Milk 13.1% (26).
- Brands: Ferrero 18.6%, Cadbury 18.5%, Lindt 17.5%, Mars 16.5%, Godiva 15.0%, Hershey 13.9%, in line with SKU counts (37, 37, 35, 33, 30, 28).

### Q4: Month-over-month and year-over-year growth

| Year | Revenue | Profit | Orders |
|---|---|---|---|
| 2023 | 6,359,036 | 2,544,205 | 249,481 |
| 2024 | 6,341,648 | 2,537,400 | 249,019 |

- Annual revenue and profit are both down 0.27%; monthly YoY growth stays between −2.2% and +2.6%.
- The biggest swings are the February dip (−12.3% in 2023, −9.1% in 2024) and the March rebound (+12.9%, +10.2%). February is weakest simply because it has fewer days.

### Q5: Weekly seasonality

- The top-ranked weeks (2024 week 1 with index 1.31, 2023 week 52 with 1.11) are calendar artifacts: they contain 9 and 8 days instead of 7 because of how week numbers wrap at year end.
- Among normal 7-day weeks the seasonality index stays between 0.96 and 1.03, weekly margin between 39.8% and 40.3%, and average discount between 5.3% and 5.9%. There is no real peak season.

### Q6: Weekday vs weekend

| Day type | Orders | Revenue | AOV | Revenue per day |
|---|---|---|---|---|
| Weekday | 356,148 | 9,076,225 | 25.48 | 17,387 |
| Weekend | 142,352 | 3,624,459 | 25.46 | 17,342 |

Weekdays win on total revenue only because there are five of them. Per day, orders (about 682) and AOV are the same.

### Q7: Pareto by brand and category

- There are 30 brand-category combinations. The top 20 (67%) produce 78.5% of profit, and the 21st crosses 80%. Profit is spread far more evenly than a true 80/20 pattern.
- Top contributors: White by Cadbury (329,354 profit, 6.5%), Praline by Mars (299,797), White by Mars (253,450), Dark by Ferrero (251,890), Praline by Lindt (251,127).
- Weakest: Milk by Mars (51,093) and Milk by Hershey (51,182), each about 1% of profit, and Truffle by Mars (99,746).

### Q8: Store format

| Format | Stores | Revenue | Share | Revenue per store | AOV | Margin |
|---|---|---|---|---|---|---|
| Airport | 30 | 3,801,619 | 29.9% | 126,721 | 25.46 | 40.00% |
| Mall | 26 | 3,297,782 | 26.0% | 126,838 | 25.42 | 40.00% |
| Online | 25 | 3,184,176 | 25.1% | 127,367 | 25.50 | 40.01% |
| Retail | 19 | 2,417,107 | 19.0% | 127,216 | 25.54 | 40.03% |

Formats rank by revenue only because they have different store counts. Per-store revenue differs by less than 0.5%, and discount rates (5.6% to 5.7%) are the same.

### Q9: Country, city and store profit

- Profit by country: Canada 1,013,262 (19.9%), UK 961,433 (18.9%), France 866,192 (17.1%), USA 863,394 (17.0%), Australia 765,319 (15.1%), Germany 612,004 (12.0%).
- Profit per store is almost identical across countries (50.6K to 51.0K), so country rank reflects store count (Canada 20 stores, Germany 12).
- Top city-country pair is Toronto, Canada (305,913, six stores). Store profit ranges only from 48,870 to 52,868; the best store is S019 (Germany).
- Because city and country are inconsistent in `stores`, city-level conclusions should be treated with caution.

### Q10: Loyalty members vs non-members

| Metric | Loyalty member | Non-member |
|---|---|---|
| Customers | 24,592 | 24,406 |
| Average lifetime revenue (CLV) | 253.57 | 254.49 |
| Orders per customer | 9.95 | 9.98 |
| AOV | 25.47 | 25.48 |
| Average discount received | 5.64% | 5.62% |

Members do not buy more often, spend more or receive better discounts. The loyalty program currently produces no measurable lift.

### Q11: Age and gender

- Middle-aged (31 to 50): 4.70M (37.7%); Senior (51 to 70): 4.71M (37.8%); Young Adult (18 to 30): 3.04M (24.4%).
- Revenue per customer is about 254 in every bracket, so Young Adults earn less only because there are fewer of them (11,971 vs about 18,500).
- Male 50.4% and Female 49.6% of revenue, with identical spend per customer (253.6 vs 254.4).

### Q12: RFM segmentation (reference date 31 Dec 2024)

| Segment | Customers | Customer share | Revenue share |
|---|---|---|---|
| Champion | 6,286 | 12.8% | 17.5% |
| Loyal Customers | 8,147 | 16.6% | 20.0% |
| New/Promising | 4,775 | 9.8% | 7.6% |
| At Risk | 12,434 | 25.4% | 30.4% |
| Churned | 17,356 | 35.4% | 24.6% |

- At Risk is the largest revenue pool (3.78M, about 304 per customer), and these customers still average about 11.5 orders each.
- Churned plus At Risk is 60.8% of customers, but the thresholds are quartile-based, so half of all customers always score R of 2 or less. Customers buy about every 73 days on average, so 50+ days since the last order is not necessarily lost. Treat Churned as a lapsed list worth testing, not a confirmed loss.
- Segment mix is the same for members and non-members (about 50% each in every segment).

---

## 9. Recommendations

| Priority | Recommendation | Evidence | KPI to track |
|---|---|---|---|
| 1 | Run a win-back campaign for At Risk customers first, then Churned | 12,434 At Risk customers worth 3.78M historically; 60.8% of customers inactive for 50+ days | Reactivation rate, revenue per reactivated customer |
| 2 | Cut blanket discounting and A/B test it with a no-discount control group | 37.6% of orders discounted, 757,673 given away, quantity unchanged at 3.0 | Units per order, AOV, profit with true unit cost |
| 3 | Redesign the loyalty program with real benefits (points, tiers, early access, member bundles) | Members match non-members on frequency, spend and discount | Member order frequency and CLV vs non-members |
| 4 | Grow by adding stores and products rather than expecting format or country effects | Revenue per store and per SKU is nearly equal everywhere; totals follow counts | Revenue per new store, per new SKU |
| 5 | Review the lowest-profit lines (Milk by Mars and Hershey, Truffle by Mars) for range cuts or repricing | About 1% of profit each | Profit per SKU after changes |
| 6 | Replace calendar-wide promotions with targeted campaigns | No seasonality or weekday effect, flat 2024 | Campaign lift vs baseline |
| 7 | Capture real unit costs and fix master data (orphan product IDs, store geography, join dates) | Data quality findings in section 5 | Share of orders with valid joins |

---

## 10. Limitations

- Results rest on a 49.9% sample of the sales file (the first 498,500 rows) and 98% of customers, so totals are about half of the full dataset.
- The data is unusually uniform (40% margin everywhere, identical loyalty and non-loyalty behaviour), which is typical of simulated data. "No difference between groups" is a valid finding here, but real data would likely show more variation.
- Cost appears to be derived from discounted revenue, so discount profitability is understated.
- No currency, returns, inventory or marketing spend data are available.

---



**To reproduce the SQL analysis**

1. Install MySQL and create the database: `CREATE DATABASE chocolate_sales;`
2. Import `sales.csv`, `customers.csv`, `products.csv`, `stores.csv` and `calendar.csv` into tables with the same names (for example with MySQL Workbench's Table Data Import Wizard).
3. Run `chocolate_sales.sql` from top to bottom. It converts date columns, adds `day_name` to `calendar`, runs the data audit, then answers Q1 to Q12.

**To open the dashboard:** download the `.pbix` file from the `powerbi` folder and open it in Power BI Desktop [add after you build it].

> Note: this analysis used 498,500 sales rows and 49,000 customer rows. Importing the full files will give larger totals.

---

## Author

**Abdul Wajid**, aspiring Data Analyst
GitHub: [@abwajid17](https://github.com/abwajid17)
