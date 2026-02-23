-- Gold table: Order summary metrics by customer segment
with orders as (
    select * from {{ ref('stg_orders') }}
),
customers as (
    select * from {{ ref('stg_customers') }}
),
final as (
    select
        c.customer_id,
        count(distinct o.order_id) as total_orders,
        sum(o.amount) as total_revenue,
        avg(o.amount) as avg_order_value,
        min(o.order_date) as first_order_date,
        max(o.order_date) as last_order_date,
        datediff('day', min(o.order_date), max(o.order_date)) as customer_lifetime_days
    from orders o
    join customers c on o.customer_id = c.customer_id
    group by 1
)
select * from final
