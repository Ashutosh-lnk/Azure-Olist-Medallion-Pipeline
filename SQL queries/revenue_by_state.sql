-- Which state drive revenue and what is their % share
CREATE OR ALTER VIEW gold.vw_state_performance AS
WITH state_rev AS (
    SELECT
        c.state,
        SUM(f.price)                     AS revenue,
        SUM(f.freight_value)             AS freight,
        COUNT(DISTINCT f.order_id)       AS total_orders,
        COUNT(DISTINCT c.customer_unique_id) AS unique_customers
    FROM gold.fact_sales f
    JOIN gold.dim_customers c ON c.customer_id = f.customer_id
    WHERE f.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY c.state
)
SELECT
    state,
    revenue,
    freight,
    total_orders,
    unique_customers,
    CAST(revenue * 1.0 / NULLIF(total_orders, 0)       AS DECIMAL(10,2)) AS avg_order_value,
    CAST(revenue * 1.0 / NULLIF(unique_customers, 0)   AS DECIMAL(10,2)) AS revenue_per_customer,
    CAST(freight * 100.0 / NULLIF(revenue, 0)          AS DECIMAL(6,2))  AS freight_share_pct,
    RANK() OVER (ORDER BY revenue DESC)                                  AS revenue_rank,
    CAST(revenue * 100.0 / SUM(revenue) OVER ()        AS DECIMAL(6,2))  AS revenue_share_pct,
    CAST(SUM(revenue) OVER (ORDER BY revenue DESC
          ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) * 100.0
          / SUM(revenue) OVER ()                       AS DECIMAL(6,2))  AS cumulative_share_pct
FROM state_rev;