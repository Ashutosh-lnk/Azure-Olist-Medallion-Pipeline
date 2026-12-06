-- What are the top 3 products in each category according to revenue?
create view gold.vw_top_products_by_category as 
with prod_rev as 
(select f.product_id,
		coalesce(p.category_name,'unknown') as category,
		sum(price) as revenue,
		count(*) as units_sold,
		count(distinct order_id) as orders
from gold.fact_sales as f join gold.dim_products as p on f.product_id=p.product_id
	where order_status not in ('cancelled','unavailable')
	group by coalesce(p.category_name,'unknown'),f.product_id),
ranked as 
(select *, 
		DENSE_RANK() over(partition by category order by revenue desc) as rank_in_category
from prod_rev)
select category,product_id,revenue,units_sold,orders,rank_in_category
from ranked
where rank_in_category <=3