
WITH open_pending_orders AS (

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

    FROM {{ ref('quarantine_orders') }}

    WHERE QUARANTINE_STATUS = 'OPEN'
      AND VALIDATION_STATUS = 'PENDING_REFERENCE'
      AND REJECTION_TYPE = 'PENDING_REFERENCE'
      AND REJECT_REASON LIKE '%MISSING_CUSTOMER_REFERENCE%'

),

eligible_orders AS (

    SELECT
        quarantined.ORDER_ID,
        quarantined.CUSTOMER_ID,
        quarantined.ORDER_DATE,
        quarantined.ORDER_STATUS,
        quarantined.PAYMENT_STATUS,
        quarantined.PAYMENT_METHOD,
        quarantined.SHIPPING_CITY,
        quarantined.SHIPPING_STATE,
        quarantined.SHIPPING_POSTAL_CODE,
        quarantined.SHIPPING_FEE,
        quarantined.DISCOUNT_AMOUNT,
        quarantined.ORDER_CHANNEL,
        quarantined.TAX_AMOUNT,
        quarantined.TOTAL_ORDER_AMOUNT,
        quarantined.CURRENCY_CODE,
        quarantined.ORDER_UPDATED_AT,

        quarantined.BATCH_ID,
        quarantined.SOURCE_FILE_NAME,
        quarantined.LOADED_AT,
        quarantined.SOURCE_ROW_NUMBER,
        quarantined.INGESTION_RUN_ID

    FROM open_pending_orders AS quarantined

    INNER JOIN {{ ref('silver_customers') }} AS customers
        ON quarantined.CUSTOMER_ID = customers.CUSTOMER_ID

)

SELECT *
FROM eligible_orders
