-- Test model: revenue by segment
SELECT
    customer_segment,
    device_type,
    SUM(revenue) AS total_revenue,
    COUNT(DISTINCT customer_id) AS unique_customers
FROM {{ ref('stg_orders') }}
WHERE order_date >= DATEADD(day, -30, CURRENT_DATE)
GROUP BY 1, 2
