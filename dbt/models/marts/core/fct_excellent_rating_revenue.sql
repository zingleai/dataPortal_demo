-- Revenue breakdown for products in the 'Excellent' rating cohort (avg_rating >= 4.5)
-- Filters dim_products to Excellent-tier products and surfaces per-product revenue
-- alongside cohort-level totals for contribution analysis.
with excellent_products as (
    select
        product_id,
        product_name,
        product_category,
        unit_price,
        avg_rating,
        review_count,
        total_units_sold,
        product_total_revenue,
        product_gross_profit,
        margin_pct,
        rating_tier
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
        review_count,
        total_units_sold,
        product_total_revenue,
        product_gross_profit,
        margin_pct,
        rating_tier,
        sum(product_total_revenue) over ()                                           as cohort_total_revenue,
        round(
            100.0 * product_total_revenue / nullif(sum(product_total_revenue) over (), 0),
            2
        )                                                                            as pct_of_cohort_revenue
    from excellent_products
)

select * from final
