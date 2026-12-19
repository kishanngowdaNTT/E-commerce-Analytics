{{
    config(
        materialized = 'incremental',
        incremental_strategy = 'merge',
        unique_key = [
            'BATCH_ID',
            'SOURCE_FILE_NAME',
            'SOURCE_ROW_NUMBER',
            'INGESTION_RUN_ID'
        ]
    )
}}

WITH rejected_orders AS (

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
        INGESTION_RUN_ID,

        REJECT_REASON,
        VALIDATION_STATUS,
        REJECTION_TYPE

    FROM {{ ref('int_orders_rejected') }}

),

new_quarantine_records AS (

    SELECT
        rejected.*,

        CAST(
            CASE
                WHEN rejected.REJECTION_TYPE = 'PENDING_REFERENCE'
                    THEN 'OPEN'
                ELSE 'CLOSED'
            END
            AS VARCHAR(20)
        ) AS QUARANTINE_STATUS,

        CURRENT_TIMESTAMP()::TIMESTAMP_NTZ AS QUARANTINED_AT,

        NULL::VARCHAR AS RECOVERED_IN_BATCH_ID,

        NULL::TIMESTAMP_NTZ AS RESOLVED_AT

    FROM rejected_orders AS rejected

    {% if is_incremental() %}

    WHERE NOT EXISTS (

        SELECT 1
        FROM {{ this }} AS existing

        WHERE existing.BATCH_ID = rejected.BATCH_ID
          AND existing.SOURCE_FILE_NAME = rejected.SOURCE_FILE_NAME
          AND existing.SOURCE_ROW_NUMBER = rejected.SOURCE_ROW_NUMBER
          AND existing.INGESTION_RUN_ID = rejected.INGESTION_RUN_ID

    )

    {% endif %}

)

SELECT *
FROM new_quarantine_records
