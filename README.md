# Chocolate Sales Analysis (2023–2024) | MySQL + Power BI

An end-to-end analysis of 1 million chocolate sales orders: data audit and business analysis in MySQL, followed by a four-page Power BI dashboard.

## Business Problem

A chocolate retailer sells through airport, mall, online and retail stores in six countries. Management needs a clear view of what drives revenue and profit, how discounts are used, and which customers are at risk of being lost.

## Objective

- Track revenue, profit, margin, orders and average order value (AOV)
- Compare products, brands, discount tiers, stores and locations
- Segment customers using RFM (Recency, Frequency, Monetary) analysis
- Turn the findings into practical recommendations

## Dataset

| Table | Rows | Description |
|---|---|---|
| sales | 1,000,000 | Orders with quantity, price, discount, revenue, cost and profit |
| customers | 50,000 | Age, gender, loyalty membership and join date |
| products | 200 | Product name, brand, category, cocoa % and weight |
| stores | 100 | Store name, city, country and store type |
| calendar | 731 | Date, year, month and week |

`sales` links to the other tables through `customer_id`, `product_id`, `store_id` and `order_date`.

## Tools

## Tools

- **MySQL:** joins, CTEs, window functions, views
- **Power BI:** data modelling, DAX, interactive dashboard
- **AI assistance:** used to choose dashboard visuals, check DAX measures and review SQL queries, and help with documentation

## Data Audit and Cleaning

- **Store countries:** countries did not match their cities, so I created `stores_clean` with corrected values.
- **Unmatched product IDs:** about $0.25M of revenue has no matching product. It is excluded from product, brand and category analysis.
- **Join dates:** about 44% of orders are dated before the customer's join date. `join_date` should be verified before it is used for analysis.

## Dashboard

### Executive Overview
<img width="1198" height="683" alt="image" src="https://github.com/user-attachments/assets/2e438029-3769-45f4-8050-362f1821a7cd" />


### Product and Discount Analysis
<img width="1205" height="677" alt="image" src="https://github.com/user-attachments/assets/a9e71d70-f974-4129-8717-bca334dfe3a5" />


### Stores and Geography
<img width="1202" height="677" alt="image" src="https://github.com/user-attachments/assets/e4088056-035d-47d5-96a8-3801fabefd40" />


### Customers and RFM
<img width="1206" height="676" alt="image" src="https://github.com/user-attachments/assets/8988ffed-7c10-45a0-96ec-7ea5a76ae930" />


## Key Metrics

| Revenue | Profit | Margin | Orders | Units Sold | AOV |
|---|---|---|---|---|---|
| $25.49M | $10.19M | 40% | 1M | 3M | $25.49 |

## Insights

1. **Revenue was flat:** about $12.74M in 2023 and $12.75M in 2024.
2. **Airport stores lead:** they bring in about 30% of revenue.
3. **Australia is the largest market**, at about $6.4M. Toronto is the top city, at about $4.6M.
4. **Praline is the top category**, at about $6.7M.
5. **Margin stays near 40% at every discount level.** AOV is lower on discounted orders ($22–24) than on full-price orders ($27).
6. **Loyalty makes little difference:** members and non-members have almost the same customer lifetime value (about $509 and $511).
7. **Half of customers need attention:** At Risk and Churned customers make up about 50% of the base.

## Recommendations

- **Win back At Risk customers first** with targeted offers, and track how many order again.
- **Grow New/Promising customers** with a follow-up offer to encourage repeat purchases.
- **Review the loyalty programme**, since members are not spending more than non-members.
- **Test discounts before expanding them.** Compare a discounted group with a control group to see whether discounts add sales.
- **Fix data quality at source**, especially product IDs, store countries and join dates.

## Limitations

The margin is almost identical across brands, stores and discount tiers, which suggests the data is synthetic. The findings show the analysis approach and should not be read as real market results.

## Author

**Abdul Wajid**
GitHub: [@abwajid17](https://github.com/abwajid17) | Email: ahmadwajid.da@gmail.com
