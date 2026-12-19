
WITH current_batch_products AS (

    SELECT DISTINCT
        PRODUCT_ID,
        BATCH_ID
    FROM {{ ref('int_products_deduplicated') }}
    WHERE PRODUCT_ID IS NOT NULL

),

available_product_keys AS (

    SELECT
        incoming.PRODUCT_ID,
        incoming.BATCH_ID AS AVAILABLE_IN_BATCH

    FROM current_batch_products AS incoming

    INNER JOIN {{ ref('silver_products') }} AS silver
        ON incoming.PRODUCT_ID = silver.PRODUCT_ID

)

SELECT
    PRODUCT_ID,
    AVAILABLE_IN_BATCH
FROM available_product_keys
