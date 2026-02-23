with orders as (

    select * from {{ ref('stg_orders') }}

),

order_items as (

    select * from {{ ref('fct_order_items') }}

),

order_items_summary as (

    select
        order_id,

        sum(product_price) as order_total,
        count(*) as item_count,
        avg(product_price) as avg_item_price

    from order_items
    group by 1

),

final as (

    select
        orders.order_id,
        orders.customer_id,
        orders.order_date,
        orders.status,

        order_items_summary.order_total as amount,
        order_items_summary.item_count,
        order_items_summary.avg_item_price,
        case
            when order_items_summary.item_count >= 5 then 'large'
            when order_items_summary.item_count >= 2 then 'medium'
            else 'small'
        end as order_size_category

    from orders
    left join order_items_summary on orders.order_id = order_items_summary.order_id

)

select * from final
