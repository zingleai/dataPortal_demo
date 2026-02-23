-- Revenue analysis for products in the Excellent rating cohort (avg_rating >= 4.5).
-- Each row represents one product; cohort_total_revenue and pct_of_cohort_revenue
-- provide the aggregate view across all Excellent-tier products.

with excellent_products as (

    select
        product_id,
        product_name,
        product_category,
        avg_rating,
        rating_tier,
        review_count,
        total_units_sold,
        product_total_revenue,
        product_gross_profit,
        margin_pct
    from {{ ref('dim_products') }}
    where rating_tier = 'Excellent'

)

select
    product_id,
    product_name,
    product_category,
    avg_rating,
    rating_tier,
    review_count,
    total_units_sold,
    product_total_revenue,
    product_gross_profit,
    margin_pct,
    sum(product_total_revenue) over ()                              as cohort_total_revenue,
    round(
        product_total_revenue * 100.0
        / nullif(sum(product_total_revenue) over (), 0),
        2
    )                                                              as pct_of_cohort_revenue

from excellent_products
order by product_total_revenue desc
