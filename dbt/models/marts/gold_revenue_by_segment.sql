-- Model: gold_revenue_by_segment
-- Revenue aggregated by customer segment and device type (30-day window)
SELECT
    customer_segment,
    device_type,
    SUM(revenue) AS total_revenue,
    COUNT(DISTINCT customer_id) AS unique_customers,
    AVG(revenue) AS avg_order_value
FROM {{ ref('stg_orders') }}
WHERE order_date >= DATEADD(day, -30, CURRENT_DATE)
GROUP BY 1, 2
