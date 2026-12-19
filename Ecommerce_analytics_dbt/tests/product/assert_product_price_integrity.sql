
SELECT
    PRODUCT_ID,
    COST_PRICE,
    SELLING_PRICE
FROM {{ ref('silver_products') }}
WHERE
       COST_PRICE < 0
    OR SELLING_PRICE <= 0
