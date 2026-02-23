-- Revenue breakdown for products in the Excellent rating cohort (avg_rating >= 4.5)
-- Filters dim_products to rating_tier = 'Excellent' and surfaces per-product
-- revenue alongside cohort-level totals and each product's percentage share.
with excellent_products as (
    select
        product_id,
        product_name,
        product_category,
        unit_price,
        avg_rating,
        rating_tier,
        review_count,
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
        total_units_sold,
        product_total_revenue,
        product_gross_profit,
        margin_pct,
        sum(product_total_revenue) over ()                                          as cohort_total_revenue,
        round(
            product_total_revenue / nullif(sum(product_total_revenue) over (), 0) * 100,
            2
        )                                                                           as pct_of_cohort_revenue
    from excellent_products
)

select * from final
