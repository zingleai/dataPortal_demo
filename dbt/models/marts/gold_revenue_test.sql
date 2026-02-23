SELECT customer_segment, SUM(revenue) AS total_revenue
FROM {{ ref('stg_orders') }}
GROUP BY 1
