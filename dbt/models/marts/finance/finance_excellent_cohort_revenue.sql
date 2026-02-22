-- Revenue breakdown for products in the Excellent rating cohort (avg_rating >= 4.5)
-- Surfaces per-product revenue contribution alongside cohort-level totals,
-- enabling finance teams to quantify how top-rated products drive overall revenue.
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
        sum(product_total_revenue) over ()                                               as cohort_total_revenue,
        round(
            product_total_revenue / nullif(sum(product_total_revenue) over (), 0) * 100,
            2
        )                                                                                as pct_of_cohort_revenue
    from excellent_products
)

select * from final
