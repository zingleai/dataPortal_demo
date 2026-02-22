-- Revenue summary for products in the Excellent rating cohort (avg_rating >= 4.5)
-- Builds directly on dim_products, filtering to rating_tier = 'Excellent'
with excellent_products as (
    select
        product_id,
        product_name,
        product_category,
        unit_price,
        avg_rating,
        rating_tier,
        review_count,
        positive_reviews,
        total_units_sold,
        product_total_revenue,
        product_gross_profit,
        margin_pct
    from {{ ref('dim_products') }}
    where rating_tier = 'Excellent'
),

final as (
    select
        product_id,
        product_name,
        product_category,
        unit_price,
        avg_rating,
        rating_tier,
        review_count,
        positive_reviews,
        total_units_sold,
        product_total_revenue,
        product_gross_profit,
        margin_pct,
        sum(product_total_revenue) over () as cohort_total_revenue
    from excellent_products
)

select * from final
