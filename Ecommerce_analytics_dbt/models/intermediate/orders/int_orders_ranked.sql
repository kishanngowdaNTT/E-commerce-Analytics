
WITH valid_orders AS (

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

    FROM {{ ref('int_orders_validated') }}

    WHERE VALIDATION_STATUS = 'VALID'

),

ranked_orders AS (

    SELECT
        *,

        ROW_NUMBER() OVER (
            PARTITION BY ORDER_ID
            ORDER BY
                ORDER_UPDATED_AT DESC NULLS LAST,
                LOADED_AT DESC NULLS LAST,
                SOURCE_ROW_NUMBER DESC NULLS LAST
        ) AS ROW_NUM

    FROM valid_orders

)

SELECT *
FROM ranked_orders
