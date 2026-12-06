-- How is revenue growing month over month?
create view gold.vw_monthly_revenue as
with monthly as (
select DATEFROMPARTS(year(order_purchase_ts),month(order_purchase_ts),1) as month_start,
		sum(price) as revenue,
		sum(freight_value) as freight,
		count(distinct order_id) as total_orders
from gold.fact_sales
where order_status not in('cancelled','unavailable')
group by DATEFROMPARTS(year(order_purchase_ts),month(order_purchase_ts),1)
)
select month_start,
		year(month_start) as [year],
		month(month_start) as month_no,
		revenue,
		freight,
		total_orders,
		cast(revenue*1.0/nullif(total_orders,0) as decimal(10,2)) as avg_monthly_order,
		lag(revenue) over(order by month_start) as prev_month_revenue,
		cast(
			(revenue- lag(revenue) over (order by month_start))*100
			/nullif(lag(revenue) over (order by month_start),0) as decimal(10,2)) as mom_growth_pct
from monthly

