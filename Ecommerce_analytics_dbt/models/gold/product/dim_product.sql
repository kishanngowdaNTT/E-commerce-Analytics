
{{
    config(
        materialized='table'
    )
}}

WITH product_dimension AS (

    SELECT
        p.PRODUCT_ID,
        p.PRODUCT_NAME,
        p.BRAND,
        p.CATEGORY,
        p.SUB_CATEGORY,
        p.COST_PRICE,
        p.SELLING_PRICE,
        p.LAUNCH_DATE,
        d.DATE_KEY AS LAUNCH_DATE_KEY,
        p.WARRANTY_MONTHS,
        p.LAST_UPDATED_AT

    FROM {{ ref('silver_products') }} p

    LEFT JOIN {{ ref('dim_date') }} d
        ON p.LAUNCH_DATE = d.FULL_DATE

)

SELECT *
FROM product_dimension
