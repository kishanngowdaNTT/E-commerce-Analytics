
WITH invalid_products AS (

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
        INGESTION_RUN_ID,

        REJECT_REASON,
        VALIDATION_STATUS,

        'INVALID' AS REJECTION_TYPE

    FROM {{ ref('int_products_validated') }}

    WHERE VALIDATION_STATUS = 'INVALID'

),

duplicate_products AS (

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
        INGESTION_RUN_ID,

        'DUPLICATE_PRODUCT_ID_IN_BATCH' AS REJECT_REASON,
        'VALID' AS VALIDATION_STATUS,

        'DUPLICATE' AS REJECTION_TYPE

    FROM {{ ref('int_products_ranked') }}

    WHERE ROW_NUM > 1

)

SELECT *
FROM invalid_products

UNION ALL BY NAME

SELECT *
FROM duplicate_products
