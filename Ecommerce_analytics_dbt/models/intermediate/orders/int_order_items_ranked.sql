
WITH valid_order_items AS (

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

    FROM {{ ref('int_order_items_validated') }}

    WHERE VALIDATION_STATUS = 'VALID'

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

    FROM valid_order_items

)

SELECT *
FROM ranked_order_items
