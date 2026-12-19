
WITH invalid_and_pending_orders AS (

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

        CASE
            WHEN VALIDATION_STATUS = 'INVALID'
                THEN 'INVALID'

            WHEN VALIDATION_STATUS = 'PENDING_REFERENCE'
                THEN 'PENDING_REFERENCE'
        END AS REJECTION_TYPE

    FROM {{ ref('int_orders_validated') }}

    WHERE VALIDATION_STATUS IN (
        'INVALID',
        'PENDING_REFERENCE'
    )

),

duplicate_orders AS (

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

        'DUPLICATE_ORDER_ID_IN_BATCH' AS REJECT_REASON,
        'VALID' AS VALIDATION_STATUS,
        'DUPLICATE' AS REJECTION_TYPE

    FROM {{ ref('int_orders_ranked') }}

    WHERE ROW_NUM > 1

)

SELECT *
FROM invalid_and_pending_orders

UNION ALL BY NAME

SELECT *
FROM duplicate_orders
