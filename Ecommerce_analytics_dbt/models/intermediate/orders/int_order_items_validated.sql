
WITH source_data AS (

    SELECT *
    FROM {{ ref('stg_order_items') }}

),

business_validation AS (

    SELECT
        s.*,

        COALESCE(
            ARRAY_TO_STRING(
                ARRAY_CONSTRUCT_COMPACT(

                    IFF(
                        s.ORDER_ITEM_ID IS NULL,
                        'MISSING_ORDER_ITEM_ID',
                        NULL
                    ),

                    IFF(
                        s.ORDER_ID IS NULL,
                        'MISSING_ORDER_ID',
                        NULL
                    ),

                    IFF(
                        s.PRODUCT_ID IS NULL,
                        'MISSING_PRODUCT_ID',
                        NULL
                    ),

                    IFF(
                        s.QUANTITY IS NULL,
                        'MISSING_OR_INVALID_QUANTITY',
                        NULL
                    ),

                    IFF(
                        s.QUANTITY <= 0,
                        'NON_POSITIVE_QUANTITY',
                        NULL
                    ),

                    IFF(
                        EXISTS (
                            SELECT 1
                            FROM {{ source('bronze', 'raw_order_items') }} AS raw
                            WHERE raw.BATCH_ID = s.BATCH_ID
                              AND raw.SOURCE_FILE_NAME = s.SOURCE_FILE_NAME
                              AND raw.SOURCE_ROW_NUMBER = s.SOURCE_ROW_NUMBER
                              AND raw.INGESTION_RUN_ID = s.INGESTION_RUN_ID
                              AND NULLIF(TRIM(raw.QUANTITY), '') IS NOT NULL
                              AND NOT REGEXP_LIKE(
                                  TRIM(raw.QUANTITY),
                                  '^[0-9]+$'
                              )
                        ),
                        'INVALID_QUANTITY_FORMAT',
                        NULL
                    ),

                    IFF(
                        s.UNIT_PRICE IS NULL,
                        'MISSING_OR_INVALID_UNIT_PRICE',
                        NULL
                    ),

                    IFF(
                        s.UNIT_PRICE < 0,
                        'NEGATIVE_UNIT_PRICE',
                        NULL
                    ),

                    IFF(
                        s.ITEM_DISCOUNT IS NULL,
                        'MISSING_OR_INVALID_ITEM_DISCOUNT',
                        NULL
                    ),

                    IFF(
                        s.ITEM_DISCOUNT < 0,
                        'NEGATIVE_ITEM_DISCOUNT',
                        NULL
                    ),

                    IFF(
                        s.ITEM_TAX IS NULL,
                        'MISSING_OR_INVALID_ITEM_TAX',
                        NULL
                    ),

                    IFF(
                        s.ITEM_TAX < 0,
                        'NEGATIVE_ITEM_TAX',
                        NULL
                    )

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

        EXISTS (
            SELECT 1
            FROM {{ ref('silver_orders') }} AS orders
            WHERE orders.ORDER_ID = b.ORDER_ID
        ) AS ORDER_REFERENCE_EXISTS,

        EXISTS (
            SELECT 1
            FROM {{ ref('silver_products') }} AS products
            WHERE products.PRODUCT_ID = b.PRODUCT_ID
        ) AS PRODUCT_REFERENCE_EXISTS

    FROM business_validation AS b

),

final_validation AS (

    SELECT
        *,

        CASE
            WHEN BUSINESS_REJECT_REASON <> ''
                THEN 'INVALID'

            WHEN NOT ORDER_REFERENCE_EXISTS
              OR NOT PRODUCT_REFERENCE_EXISTS
                THEN 'PENDING_REFERENCE'

            ELSE 'VALID'
        END AS VALIDATION_STATUS,

        CASE
            WHEN BUSINESS_REJECT_REASON <> ''
                THEN BUSINESS_REJECT_REASON

            ELSE COALESCE(
                ARRAY_TO_STRING(
                    ARRAY_CONSTRUCT_COMPACT(

                        IFF(
                            NOT ORDER_REFERENCE_EXISTS,
                            'MISSING_ORDER_REFERENCE',
                            NULL
                        ),

                        IFF(
                            NOT PRODUCT_REFERENCE_EXISTS,
                            'MISSING_PRODUCT_REFERENCE',
                            NULL
                        )

                    ),
                    '; '
                ),
                ''
            )
        END AS REJECT_REASON

    FROM reference_validation

)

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
    INGESTION_RUN_ID,

    REJECT_REASON,
    VALIDATION_STATUS

FROM final_validation
