-- Revenue metrics for the Excellent rating cohort (avg_rating >= 4.5)
-- Filters dim_products to only Excellent-rated products and surfaces
-- per-product revenue alongside cohort-level totals and share metrics.

with excellent_products as (
    select
        product_id,
        product_name,
        product_category,
        avg_rating,
        rating_tier,
        review_count,
        positive_reviews,
        negative_reviews,
        unit_price,
        unit_margin,
        margin_pct,
        total_units_sold,
        product_total_revenue,
        product_gross_profit
    from {{ ref('dim_products') }}
    where rating_tier = 'Excellent'
),

final as (
    select
        product_id,
        product_name,
        product_category,
        avg_rating,
        rating_tier,
        review_count,
        positive_reviews,
        negative_reviews,
        unit_price,
        unit_margin,
        margin_pct,
        total_units_sold,
        product_total_revenue,
        product_gross_profit,
        sum(product_total_revenue) over ()                                            as cohort_total_revenue,
        round(
            product_total_revenue / nullif(sum(product_total_revenue) over (), 0) * 100,
            2
        )                                                                             as pct_of_cohort_revenue
    from excellent_products
)

select * from final
