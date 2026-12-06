-- What are average delivery days and late % by state and month?
CREATE OR ALTER VIEW gold.vw_delivery_performance AS
WITH order_level AS (
    SELECT
        f.order_id,
        c.state,
        MIN(f.order_purchase_ts)             AS purchase_ts,
        MIN(f.order_delivered_ts)            AS delivered_ts,
        MIN(f.order_estimated_delivery_ts)   AS estimated_ts
    FROM gold.fact_sales f
    JOIN gold.dim_customers c ON c.customer_id = f.customer_id
    WHERE f.order_status = 'delivered'
      AND f.order_delivered_ts IS NOT NULL
    GROUP BY f.order_id, c.state
)
SELECT
    state,
    DATEFROMPARTS(YEAR(purchase_ts), MONTH(purchase_ts), 1)             AS month_start,
    COUNT(*)                                                            AS delivered_orders,
    CAST(AVG(DATEDIFF(DAY, purchase_ts, delivered_ts) * 1.0) AS DECIMAL(6,2))   AS avg_delivery_days,
    CAST(AVG(DATEDIFF(DAY, purchase_ts, estimated_ts) * 1.0) AS DECIMAL(6,2))   AS avg_estimated_days,
    SUM(CASE WHEN delivered_ts > estimated_ts THEN 1 ELSE 0 END)        AS late_orders,
    CAST(SUM(CASE WHEN delivered_ts > estimated_ts THEN 1 ELSE 0 END) * 100.0
         / COUNT(*) AS DECIMAL(6,2))                                    AS late_pct
FROM order_level
GROUP BY state, DATEFROMPARTS(YEAR(purchase_ts), MONTH(purchase_ts), 1);