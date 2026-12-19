
WITH source_data AS (

    SELECT *
    FROM {{ ref('stg_orders') }}

),

business_validation AS (

    SELECT
        s.*,

        COALESCE(
            ARRAY_TO_STRING(
                ARRAY_CONSTRUCT_COMPACT(

                    IFF(ORDER_ID IS NULL, 'MISSING_ORDER_ID', NULL),

                    IFF(CUSTOMER_ID IS NULL, 'MISSING_CUSTOMER_ID', NULL),

                    IFF(ORDER_DATE IS NULL, 'MISSING_OR_INVALID_ORDER_DATE', NULL),

                    IFF(ORDER_STATUS IS NULL, 'MISSING_ORDER_STATUS', NULL),

                    IFF(PAYMENT_STATUS IS NULL, 'MISSING_PAYMENT_STATUS', NULL),

                    IFF(PAYMENT_METHOD IS NULL, 'MISSING_PAYMENT_METHOD', NULL),

                    IFF(SHIPPING_CITY IS NULL, 'MISSING_SHIPPING_CITY', NULL),

                    IFF(SHIPPING_STATE IS NULL, 'MISSING_SHIPPING_STATE', NULL),

                    IFF(SHIPPING_POSTAL_CODE IS NULL, 'MISSING_SHIPPING_POSTAL_CODE', NULL),

                    IFF(SHIPPING_FEE IS NULL, 'MISSING_OR_INVALID_SHIPPING_FEE', NULL),

                    IFF(SHIPPING_FEE < 0, 'NEGATIVE_SHIPPING_FEE', NULL),

                    IFF(DISCOUNT_AMOUNT IS NULL, 'MISSING_OR_INVALID_DISCOUNT_AMOUNT', NULL),

                    IFF(DISCOUNT_AMOUNT < 0, 'NEGATIVE_DISCOUNT_AMOUNT', NULL),

                    IFF(ORDER_CHANNEL IS NULL, 'MISSING_ORDER_CHANNEL', NULL),

                    IFF(TAX_AMOUNT IS NULL, 'MISSING_OR_INVALID_TAX_AMOUNT', NULL),

                    IFF(TAX_AMOUNT < 0, 'NEGATIVE_TAX_AMOUNT', NULL),

                    IFF(TOTAL_ORDER_AMOUNT IS NULL, 'MISSING_OR_INVALID_TOTAL_ORDER_AMOUNT', NULL),

                    IFF(TOTAL_ORDER_AMOUNT < 0, 'NEGATIVE_TOTAL_ORDER_AMOUNT', NULL),

                    IFF(CURRENCY_CODE IS NULL, 'MISSING_CURRENCY_CODE', NULL),

                    IFF(ORDER_UPDATED_AT IS NULL, 'MISSING_OR_INVALID_ORDER_UPDATED_AT', NULL)

                ),
                '; '
            ),
            ''
        ) AS BUSINESS_REJECT_REASON

    FROM source_data AS s

),

reference_validation AS (

    SELECT
        b.*,

        CASE
            WHEN b.BUSINESS_REJECT_REASON <> ''
                THEN 'INVALID'

            WHEN NOT EXISTS (

                SELECT 1
                FROM {{ ref('silver_customers') }} AS customer
                WHERE customer.CUSTOMER_ID = b.CUSTOMER_ID

            )
                THEN 'PENDING_REFERENCE'

            ELSE 'VALID'
        END AS VALIDATION_STATUS

    FROM business_validation AS b

)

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

    CASE
        WHEN VALIDATION_STATUS = 'INVALID'
            THEN BUSINESS_REJECT_REASON

        WHEN VALIDATION_STATUS = 'PENDING_REFERENCE'
            THEN 'MISSING_CUSTOMER_REFERENCE'

        ELSE ''
    END AS REJECT_REASON,

    VALIDATION_STATUS

FROM reference_validation
