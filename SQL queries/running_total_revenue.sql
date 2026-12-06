-- what is cumulative revenue and the underlying trend
create view gold.vw_revenue_running_total as 
select month_start,
		revenue,
		sum(revenue) over(order by month_start) as running_total_revenue,
		cast(avg(revenue) over(order by month_start rows between 2 preceding and current row) as decimal(10,2)) as [3m_avg_trend]
from gold.vw_monthly_revenue