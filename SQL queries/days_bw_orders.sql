-- How many days pass between a customer's orders?
CREATE OR ALTER VIEW gold.vw_customer_order_history AS
WITH orders_cust AS (
    SELECT
        c.customer_unique_id,
        f.order_id,
        MIN(f.order_purchase_ts) AS order_ts,
        SUM(f.price)             AS order_value
    FROM gold.fact_sales f
    JOIN gold.dim_customers c ON c.customer_id = f.customer_id
    WHERE f.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY c.customer_unique_id, f.order_id
)
SELECT
    customer_unique_id,
    order_id,
    order_ts,
    order_value,
    ROW_NUMBER() OVER (PARTITION BY customer_unique_id ORDER BY order_ts) AS order_seq,
    FIRST_VALUE(order_ts) OVER (
        PARTITION BY customer_unique_id ORDER BY order_ts
        ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING)          AS first_order_ts,
    LAG(order_ts) OVER (PARTITION BY customer_unique_id ORDER BY order_ts) AS prev_order_ts,
    DATEDIFF(DAY,
        LAG(order_ts) OVER (PARTITION BY customer_unique_id ORDER BY order_ts),
        order_ts)                                                          AS days_since_prev_order
FROM orders_cust;