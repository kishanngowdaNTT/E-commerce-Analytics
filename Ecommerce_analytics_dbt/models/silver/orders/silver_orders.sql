
{{
    config(
        materialized = 'incremental',
        incremental_strategy = 'merge',
        unique_key = 'ORDER_ID',

        post_hook = [
            "UPDATE {{ ref('quarantine_orders') }} AS q
             SET
                QUARANTINE_STATUS = 'RESOLVED',
                RECOVERED_IN_BATCH_ID = '{{ var(\"batch_id\") }}',
                RESOLVED_AT = CURRENT_TIMESTAMP()::TIMESTAMP_NTZ
             FROM {{ this }} AS s
             WHERE q.ORDER_ID = s.ORDER_ID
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

WITH current_batch_orders AS (

    SELECT
        ORDER_ID,
        CUSTOMER_ID,
        ORDER_DATE,
        ORDER_STATUS,
        PAYMENT_STATUS,
        PAYMENT_METHOD,
        SHIPPING_CITY,
        SHIPPING_STATE,
        SHIPPING_POSTAL_CODE,
        SHIPPING_FEE,
        DISCOUNT_AMOUNT,
        ORDER_CHANNEL,
        TAX_AMOUNT,
        TOTAL_ORDER_AMOUNT,
        CURRENCY_CODE,
        ORDER_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID

    FROM {{ ref('int_orders_deduplicated') }}

),

recovered_orders AS (

    SELECT
        ORDER_ID,
        CUSTOMER_ID,
        ORDER_DATE,
        ORDER_STATUS,
        PAYMENT_STATUS,
        PAYMENT_METHOD,
        SHIPPING_CITY,
        SHIPPING_STATE,
        SHIPPING_POSTAL_CODE,
        SHIPPING_FEE,
        DISCOUNT_AMOUNT,
        ORDER_CHANNEL,
        TAX_AMOUNT,
        TOTAL_ORDER_AMOUNT,
        CURRENCY_CODE,
        ORDER_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID

    FROM {{ ref('int_orders_ready_for_reprocessing') }}

),

combined_orders AS (

    SELECT * FROM current_batch_orders

    UNION ALL

    SELECT * FROM recovered_orders

),

ranked_orders AS (

    SELECT
        *,

        ROW_NUMBER() OVER (
            PARTITION BY ORDER_ID
            ORDER BY
                ORDER_UPDATED_AT DESC NULLS LAST,
                LOADED_AT DESC NULLS LAST,
                SOURCE_ROW_NUMBER DESC NULLS LAST,
                SOURCE_FILE_NAME DESC NULLS LAST,
                INGESTION_RUN_ID DESC NULLS LAST
        ) AS ROW_NUM

    FROM combined_orders

),

deduplicated_orders AS (

    SELECT
        ORDER_ID,
        CUSTOMER_ID,
        ORDER_DATE,
        ORDER_STATUS,
        PAYMENT_STATUS,
        PAYMENT_METHOD,
        SHIPPING_CITY,
        SHIPPING_STATE,
        SHIPPING_POSTAL_CODE,
        SHIPPING_FEE,
        DISCOUNT_AMOUNT,
        ORDER_CHANNEL,
        TAX_AMOUNT,
        TOTAL_ORDER_AMOUNT,
        CURRENCY_CODE,
        ORDER_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID

    FROM ranked_orders

    WHERE ROW_NUM = 1

),

eligible_orders AS (

    SELECT
        incoming.*

    FROM deduplicated_orders AS incoming

    {% if is_incremental() %}

    WHERE NOT EXISTS (

        SELECT 1
        FROM {{ this }} AS existing

        WHERE existing.ORDER_ID = incoming.ORDER_ID
          AND existing.ORDER_UPDATED_AT IS NOT NULL
          AND (
            incoming.ORDER_UPDATED_AT IS NULL
            OR incoming.ORDER_UPDATED_AT <= existing.ORDER_UPDATED_AT
        )

    )

    {% endif %}

)

SELECT *
FROM eligible_orders
