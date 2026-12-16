create database chocolate_sales;

use chocolate_sales;

set global local_infile=1;

-- sales table import 

load data local infile "D:/Chocolate Sales 2023-2024/sales.csv"
into table sales
character set utf8mb4
fields terminated by ',' optionally enclosed by '"'
lines terminated by '\r\n'
ignore 1 rows;

-- customer table import

load data local infile "D:/Chocolate Sales 2023-2024/customers.csv"
into table customers
character set utf8mb4
fields terminated by ',' optionally enclosed by '"'
lines terminated by '\r\n'
ignore 1 rows;

-- product table import 

load data local infile "D:/Chocolate Sales 2023-2024/products.csv"
into table products
character set utf8mb4
fields terminated by ',' optionally enclosed by '"'
lines terminated by '\r\n'
ignore 1 rows;





select * from sales;
select * from customers;
select * from products;
select * from calendar;
select * from stores;


select count(*), count(distinct product_id) from products;      -- expect 200, 200
select category, count(*) from products group by category;      -- expect 5 categories only
select distinct length(product_id) from products;               -- expect 5 only

select count(*) as orphan_rows, round(sum(revenue),2) as orphan_revenue
from sales s
left join products p on s.product_id = p.product_id
where p.product_id is null;




/* Data Audit */

-- Row count & Duplicates
select count(*) as total_rows,
	   count(distinct order_id) as unique_orders,
       count(*) - count(distinct order_id) as duplicate_orders_ids
from sales;

-- Missing values

select sum(case when order_id is null or trim(order_id)='' then 1 else 0 end) as missing_order_id,
       sum(case when order_date is null or trim(order_date)='' then 1 else 0 end) as missing_order_date,
       sum(case when product_id is null or trim(product_id)='' then 1 else 0 end) as missing_product_id,
       sum(case when store_id is null or trim(store_id)='' then 1 else 0 end) as missing_store_id,
       sum(case when customer_id is null or trim(customer_id)='' then 1 else 0 end) as missing_customer_id,
       sum(case when quantity is null then 1 else 0 end) as missing_quantity,
       sum(case when unit_price is null then 1 else 0 end ) as missing_unit_price,
       sum(case when discount is null then 1 else 0 end) as missing_discount,
       sum(case when revenue is null then 1 else 0 end) as missing_revenue,
       sum(case when cost is null then 1 else 0 end) as missing_cost,
       sum(case when profit is null then 1 else 0 end) as missing_profit
from sales;


-- Range,Outlier & Negative value

select max(order_date) as latest_date,
       min(order_date) as earliest_date,
       max(quantity) as max_quantity,min(quantity) as min_quantity,
       max(unit_price) as max_price,min(unit_price) as min_price,
       max(discount) as max_discount,min(discount) as min_discount,
	   sum(case when quantity<=0 then 1 else 0 end) as invalid_qty_row,
       sum(case when unit_price<=0 then 1 else 0 end) as invalid_price,
       sum(case when discount < 0 or discount > 1 then 1 else 0 end) as invalid_discount_rows
from sales;


-- Inconsistent Country & City

create table stores_clean as
select store_id, store_name, city,
       case city
            when 'Toronto'   then 'Canada'
            when 'Paris'     then 'France'
            when 'London'    then 'UK'
            when 'New York'  then 'USA'
            when 'Sydney'    then 'Australia'
            when 'Melbourne' then 'Australia'
            when 'Berlin'    then 'Germany'
       end country,
       store_type
from stores;

select * from stores_clean;

---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------




-- Q1: Executive KPI Scorecard

select round(sum(revenue),2) as Total_Revenue,
       round(sum(cost),2) Total_Cost,
       round(sum(profit),2) Total_Profit,
       round(sum(profit)/sum(revenue)*100,2) as Profit_Margin_Pct,
       sum(quantity) Total_Units_Sold,
       count(order_id) Total_Orders,
       round(sum(revenue)/count(order_id),2) AOV
from sales;


-- Q2: Discount Tier Erosion & Profitability Threshold Analysis

with discount_tiers as (
   select order_id,quantity,discount,revenue,profit,cost,
          case when discount = 0 then "No Discount"
               when discount <= 0.10 then "1%-10%"
               when discount <= 0.20 then "11%-20%"
               when discount > 0.20 then "Heavy Discount"
		  end as Discount_tier
	from sales
) 
select discount_tier,
       count(distinct order_id) as Total_Orders,
       round(sum(revenue)/count(distinct order_id),2) as Avg_Basket_Size,
       round(sum(revenue),2) as Total_Revenue,
       round(sum(profit),2) as Total_Profit,
       round(sum(profit)/sum(revenue)*100,2) as Profit_Margin_Pct,
       sum(case when profit < 0 then 1 else 0 end) as loss_making_transactions
 from discount_tiers
 group by discount_tier
 order by min(discount);
 
 
 -- Q3: Price vs. Volume Variance (High-Revenue Low-Margin vs. High-Profit SKUs)
 
 with product_metrics as (
 select p.product_id,p.product_name,p.brand,p.category,
        round(sum(revenue),2) as Total_Revenue,
        round(sum(profit),2) Total_Profit,
        sum(quantity) Total_Qty,
        round(avg(discount)*100,2) Avg_Dct_Pct,
        round(sum(profit)/sum(revenue)*100,2) Profit_Margin_Pct,
        round(percent_rank() over(order by sum(revenue)),2) as rev_percentile,
        round(percent_rank() over(order by sum(profit)/sum(revenue)),2) as margin_percentile
 from sales s 
 inner join products p 
 on s.product_id=p.product_id
 group by p.product_id,p.product_name,p.brand,p.category
)
select product_id,product_name,brand,total_revenue,total_qty,avg_dct_pct,total_profit,profit_margin_pct,
       case when rev_percentile >=0.75 and margin_percentile >=0.75 then "Star SKU(High Revenue,High Margin)"
            when rev_percentile >=0.75 and margin_percentile <=0.40 then "Discount-Driven Volume Trap"
            when rev_percentile <=0.40 and margin_percentile >=0.75 then "Hidden Gem(Niche High Margin)"
            else "Standard SKU"
	   end as portfolio_classification
from product_metrics
order by total_revenue desc;


-- Q4: Month-over-Month (MoM) & Year-over-Year (YoY) Revenue & Profit Growth

with monthly_sales as (
  select c.year,c.month,
         round(sum(revenue),2) monthly_revenue,
         round(sum(profit),2) monthly_profit,
		 count(distinct order_id) monthly_orders
  from sales s 
  inner join calendar c 
  on s.order_date=c.date
  group by c.year,c.month
)
select 
	year,month,monthly_revenue,monthly_profit,monthly_orders,
	lag(monthly_revenue,1) over(order by year,month) prev_month_revenue,
    round(((monthly_revenue - lag(monthly_revenue,1) over(order by year,month))/lag(monthly_revenue,1) over(order by year,month))*100,2) mom_revenue_growth_pct,
    lag(monthly_revenue,12) over(order by year,month) prev_year_revenue,
    round(((monthly_revenue- lag(monthly_revenue,12) over(order by year,month))/lag(monthly_revenue,12) over(order by year,month))*100,2) yoy_revenue_growth_pct,
    round(sum(monthly_revenue) over(partition by year order by month),2) ytd_revenue
from monthly_sales
order by year,month;


-- Q5: Peak Weekly Seasonality & Margin Shift Index

with weekly_perf as (
 select c.year,c.week,
       min(date) week_start_date,
       round(sum(revenue),2) Weekly_Revenue,
       round(sum(profit),2) Weekly_Profit,
       round((sum(profit)/sum(revenue))*100,2) weekly_margin_pct,
       round(avg(discount)*100,2) avg_discount_pct
 from sales s 
 inner join calendar c
 on s.order_date=c.date
 group by c.year,c.week
)
select year,week,week_start_date,weekly_revenue,weekly_profit,weekly_margin_pct,avg_discount_pct,
       round(avg(weekly_revenue) over(partition by year),2) avg_annual_weekly_rev,
       round(weekly_revenue/avg(weekly_revenue) over(partition by year),2) seasonality_index
from weekly_perf
order by seasonality_index desc;


-- Q6: Weekday vs. Weekend Shopping Behavior


select day_name,case when day_name in ("Saturday","Sunday") then "Weekend" else "Weekday" end Day_Type,
count(order_id) Total_Orders,
round(sum(revenue),2) Total_Revenue,
round(sum(revenue)/count(order_id),2) AOV
from sales s 
inner join calendar c 
on s.order_date=c.date
group by day_name,day_type
order by day_type desc;



-- Q7: Pareto 80/20 Profit Analysis by Brand & Category

with brand_profit as (
   select category,brand,
          round(sum(revenue),2) total_revenue,
          round(sum(profit),2) total_profit
   from sales s 
   inner join products p on s.product_id=p.product_id
   group by category,brand
)
select category,brand,total_revenue,total_profit,
		round(sum(total_profit) over(order by total_profit desc),2) cumulative_profit,
        round((sum(total_profit) over(order by total_profit desc)/sum(total_profit) over())*100,2) cumulative_profit_pct,
        case when sum(total_profit) over(order by total_profit desc)/sum(total_profit) over() <= 0.80 then "Top 80% Core Driver" else "Bottom 20% Tail" end pareto_segment
from brand_profit
order by total_profit desc;


-- Q8: Store Format Efficiency & Channel Benchmarking

select store_type,
       round(sum(revenue),2) total_revenue,
       round(sum(revenue)/count(distinct st.store_id),2) revenue_per_store,
       count(order_id) total_orders,
       round(sum(revenue)/count(order_id),2) AOV,
       round(avg(discount)*100,2) avg_discount_pct,
       round((sum(profit)/sum(revenue))*100,2) profit_margin_pct
from sales s
inner join stores_clean st on s.store_id=st.store_id
group by store_type
order by total_revenue desc;


-- Q9: Which country and city markets drive the highest profit, and which stores rank in the Top 3 within each country?

-- Country level
select country,
       round(sum(profit),2) total_profit
from sales s 
inner join stores_clean st on s.store_id=st.store_id
group by country
order by total_profit desc
limit 1;

-- City Level

with city_profit as (
     select country,city,
       round(sum(profit),2) as total_profit,
       row_number() over(partition by city order by sum(profit) desc) Rnk
     from sales s 
     inner join stores_clean st on s.store_id=st.store_id
     group by country,city
)
select country,city,total_profit
from city_profit
where rnk=1
order by total_profit desc;


-- which stores rank in the Top 3 within each country?
with region_profit as (
select country,city,store_type,st.store_id,store_name,
       round(sum(profit),2) total_profit
from sales s 
inner join stores_clean st on s.store_id=st.store_id
group by country,city,store_type,st.store_id,store_name
),
store_ranking as (
select country,city,store_id,store_name,total_profit,
       dense_rank() over(partition by country order by total_profit desc) Rnk
from region_profit
)
select *
from store_ranking
where rnk<=3
order by country,rnk;



-- Q10: How do loyalty_member customers compare against non-members in purchase frequency, Customer Lifetime Value (CLV), AOV, and average discount utilized?


with customer_summary as (
    select c.customer_id,loyalty_member,
           count(order_id) order_frequency,
           round(sum(revenue),2) lifetime_revenue,
           sum(quantity) total_units,
           round(sum(revenue)/count(order_id),2) AOV,
           round(avg(discount),2) avg_discount
	from sales s 
    inner join customers c on s.customer_id=c.customer_id
    group by c.customer_id,loyalty_member
)
select case when loyalty_member=1 then "Loyalty Member" else "Non-member" end membership_status,
       count(customer_id) total_customers,
       round(avg(lifetime_revenue),2) avg_clv_revenue,
       round(avg(order_frequency),2) avg_order_per_customer,
       round(avg(aov),2) aov_per_customer,
       round(avg(avg_discount)*100,2) avg_discount_received_pct
from customer_summary
group by loyalty_member;


-- Q11: Which age brackets and gender segments contribute the highest revenue?

select case when age <=30 then "Young Adult"
            when age between 30 and 50 then "Middle-aged Adult"
            when age > 50 then "Senior" end Age_Bracket,
       round(sum(revenue),2) total_revenue
from sales s 
inner join customers c on s.customer_id=c.customer_id
group by case when age <=30 then "Young Adult" when age between 30 and 50 then "Middle-aged Adult" when age > 50 then "Senior" end
order by total_revenue desc;


select gender,round(sum(revenue),2) total_revenue
from sales s 
inner join customers c on s.customer_id=c.customer_id
group by gender
order by total_revenue desc;



-- Q12: RFM Customer Segmentation (Recency, Frequency, Monetary Scoring)


with max_date as (
     select max(order_date) as latest_order_date
     from sales
),
rfm_raw as (
	 select c.customer_id,loyalty_member,
            datediff((select latest_order_date from max_date),max(order_date)) recency_days,
            count(order_id) frequency,
            round(sum(revenue),2) monetary
	from sales s 
    inner join customers c on s.customer_id=c.customer_id
    group by c.customer_id,loyalty_member
),
rfm_scores as (
	select *,
           ntile(4) over(order by recency_days desc) r_score,
           ntile(4) over(order by frequency) f_score,
           ntile(4) over(order by monetary) m_score
	from rfm_raw
),
rfm_segments as (
    select *,
             case when r_score=4 and f_score>=3 and m_score>=3 then "Champion"
                  when r_score>=3 and f_score>=3 then "Loyal Customers"
                  when r_score>=3 and f_score<=2 then "New/Promising"
                  when r_score<=2 and (f_score>=3 or m_score>=3) then "At Risk"
                  else "Churned" end customer_segment
	from rfm_scores
),
segment_summary as (
     select customer_segment,
       count(customer_id) customer_count,
       round(sum(monetary),2) segment_total_revenue
	 from rfm_segments
     group by customer_segment
)
select *,round(customer_count/sum(customer_count) over()*100,2) customer_share_pct,
         round(segment_total_revenue/sum(segment_total_revenue) over()*100,2) revenue_share_pct
from segment_summary
order by segment_total_revenue desc;


-- --------------------------------------------------------------------------------------------------------------------------------------------------------------------------



create or replace view rfm_analysis as with max_date as (
     select max(order_date) as latest_order_date
     from sales
),
rfm_raw as (
	 select c.customer_id,loyalty_member,
            datediff((select latest_order_date from max_date),max(order_date)) recency_days,
            count(order_id) frequency,
            round(sum(revenue),2) monetary
	from sales s 
    inner join customers c on s.customer_id=c.customer_id
    group by c.customer_id,loyalty_member
),
rfm_scores as (
	select *,
           ntile(4) over(order by recency_days desc) r_score,
           ntile(4) over(order by frequency) f_score,
           ntile(4) over(order by monetary) m_score
	from rfm_raw
),
rfm_segments as (
    select *,
             case when r_score=4 and f_score>=3 and m_score>=3 then "Champion"
                  when r_score>=3 and f_score>=3 then "Loyal Customers"
                  when r_score>=3 and f_score<=2 then "New/Promising"
                  when r_score<=2 and (f_score>=3 or m_score>=3) then "At Risk"
                  else "Churned" end customer_segment
	from rfm_scores
),
segment_summary as (
     select customer_segment,
       count(customer_id) customer_count,
       round(sum(monetary),2) segment_total_revenue
	 from rfm_segments
     group by customer_segment
)
select *,round(customer_count/sum(customer_count) over()*100,2) customer_share_pct,
         round(segment_total_revenue/sum(segment_total_revenue) over()*100,2) revenue_share_pct
from segment_summary
order by segment_total_revenue;
