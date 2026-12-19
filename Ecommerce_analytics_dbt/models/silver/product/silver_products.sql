
{{
    config(
        materialized = 'incremental',
        incremental_strategy = 'merge',
        unique_key = 'PRODUCT_ID'
    )
}}

WITH incoming_products AS (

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

    FROM {{ ref('int_products_deduplicated') }}

),

eligible_products AS (

    SELECT
        incoming.*

    FROM incoming_products AS incoming

    {% if is_incremental() %}

    WHERE NOT EXISTS (

        SELECT 1
        FROM {{ this }} AS existing

        WHERE existing.PRODUCT_ID = incoming.PRODUCT_ID

          AND (
              existing.LAST_UPDATED_AT IS NOT NULL
              AND incoming.LAST_UPDATED_AT <= existing.LAST_UPDATED_AT
          )

    )

    {% endif %}

)

SELECT *
FROM eligible_products
