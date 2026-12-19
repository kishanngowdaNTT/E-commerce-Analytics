
{{
    config(
        materialized = 'incremental',
        incremental_strategy = 'merge',
        unique_key = 'ORDER_ITEM_ID',

        post_hook = [
            "UPDATE {{ ref('quarantine_order_items') }} AS q
             SET
                QUARANTINE_STATUS = 'RESOLVED',
                RECOVERED_IN_BATCH_ID = '{{ var(\"batch_id\") }}',
                RESOLVED_AT = CURRENT_TIMESTAMP()::TIMESTAMP_NTZ
             FROM {{ this }} AS s
             WHERE q.ORDER_ITEM_ID = s.ORDER_ITEM_ID
               AND q.BATCH_ID = s.BATCH_ID
               AND q.SOURCE_FILE_NAME = s.SOURCE_FILE_NAME
               AND q.SOURCE_ROW_NUMBER = s.SOURCE_ROW_NUMBER
               AND q.INGESTION_RUN_ID = s.INGESTION_RUN_ID
               AND q.QUARANTINE_STATUS = 'OPEN'
               AND q.VALIDATION_STATUS = 'PENDING_REFERENCE'
               AND q.REJECTION_TYPE = 'PENDING_REFERENCE'"
        ]
    )
}}

WITH current_batch_order_items AS (

    SELECT
        ORDER_ITEM_ID,
        ORDER_ID,
        PRODUCT_ID,
        QUANTITY,
        UNIT_PRICE,
        ITEM_DISCOUNT,
        ITEM_TAX,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID

    FROM {{ ref('int_order_items_deduplicated') }}

),

recovered_order_items AS (

    SELECT
        ORDER_ITEM_ID,
        ORDER_ID,
        PRODUCT_ID,
        QUANTITY,
        UNIT_PRICE,
        ITEM_DISCOUNT,
        ITEM_TAX,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID

    FROM {{ ref('int_order_items_ready_for_reprocessing') }}

),

combined_order_items AS (

    SELECT * FROM current_batch_order_items

    UNION ALL

    SELECT * FROM recovered_order_items

),

ranked_order_items AS (

    SELECT
        *,

        ROW_NUMBER() OVER (
            PARTITION BY ORDER_ITEM_ID
            ORDER BY
                LOADED_AT DESC NULLS LAST,
                SOURCE_ROW_NUMBER DESC NULLS LAST,
                SOURCE_FILE_NAME DESC NULLS LAST,
                INGESTION_RUN_ID DESC NULLS LAST
        ) AS ROW_NUM

    FROM combined_order_items

),

deduplicated_order_items AS (

    SELECT
        ORDER_ITEM_ID,
        ORDER_ID,
        PRODUCT_ID,
        QUANTITY,
        UNIT_PRICE,
        ITEM_DISCOUNT,
        ITEM_TAX,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID

    FROM ranked_order_items

    WHERE ROW_NUM = 1

),

new_order_items AS (

    SELECT
        incoming.*

    FROM deduplicated_order_items AS incoming

    {% if is_incremental() %}

    WHERE NOT EXISTS (

        SELECT 1
        FROM {{ this }} AS existing

        WHERE existing.ORDER_ITEM_ID = incoming.ORDER_ITEM_ID

    )

    {% endif %}

)

SELECT *
FROM new_order_items
