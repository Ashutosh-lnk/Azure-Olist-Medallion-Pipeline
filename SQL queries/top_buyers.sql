-- Who are the top 25% spenders, and repeat vs one-time buyers?
CREATE OR ALTER VIEW gold.vw_customer_segments AS
WITH cust AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT f.order_id) AS total_orders,
        SUM(f.price)               AS total_spent,
        MIN(f.order_purchase_ts)   AS first_order_ts,
        MAX(f.order_purchase_ts)   AS last_order_ts
    FROM gold.fact_sales f
    JOIN gold.dim_customers c ON c.customer_id = f.customer_id
    WHERE f.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY c.customer_unique_id
)
SELECT
    customer_unique_id,
    total_orders,
    total_spent,
    first_order_ts,
    last_order_ts,
    CASE WHEN total_orders > 1 THEN 'Repeat' ELSE 'One-time' END AS customer_type,
    NTILE(4) OVER (ORDER BY total_spent DESC)                    AS spend_quartile,   
    CASE WHEN NTILE(4) OVER (ORDER BY total_spent DESC) = 1
         THEN 'Top 25%' ELSE 'Other' END                         AS spend_segment
FROM cust;