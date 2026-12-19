
WITH valid_products AS (

    SELECT
        PRODUCT_ID,
        PRODUCT_NAME,
        BRAND,
        CATEGORY,
        SUB_CATEGORY,
        COST_PRICE,
        SELLING_PRICE,
        LAUNCH_DATE,
        WARRANTY_MONTHS,
        LAST_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID

    FROM {{ ref('int_products_validated') }}

    WHERE VALIDATION_STATUS = 'VALID'

),

ranked_products AS (

    SELECT
        *,

        ROW_NUMBER() OVER (
            PARTITION BY PRODUCT_ID
            ORDER BY
                LAST_UPDATED_AT DESC NULLS LAST,
                LOADED_AT DESC NULLS LAST,
                SOURCE_ROW_NUMBER DESC NULLS LAST
        ) AS ROW_NUM

    FROM valid_products

)

SELECT *
FROM ranked_products
