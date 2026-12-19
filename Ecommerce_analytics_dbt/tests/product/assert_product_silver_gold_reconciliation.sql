
WITH silver_products AS (
    SELECT PRODUCT_ID
    FROM {{ ref('silver_products') }}
),

gold_products AS (
    SELECT PRODUCT_ID
    FROM {{ ref('dim_product') }}
)

SELECT
    'MISSING_IN_GOLD' AS ISSUE,
    s.PRODUCT_ID
FROM silver_products s
LEFT JOIN gold_products g
    ON s.PRODUCT_ID = g.PRODUCT_ID
WHERE g.PRODUCT_ID IS NULL

UNION ALL

SELECT
    'UNEXPECTED_IN_GOLD' AS ISSUE,
    g.PRODUCT_ID
FROM gold_products g
LEFT JOIN silver_products s
    ON g.PRODUCT_ID = s.PRODUCT_ID
WHERE s.PRODUCT_ID IS NULL
