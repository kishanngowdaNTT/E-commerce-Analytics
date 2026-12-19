
WITH open_pending_order_items AS (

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

    FROM {{ ref('quarantine_order_items') }}

    WHERE QUARANTINE_STATUS = 'OPEN'
      AND VALIDATION_STATUS = 'PENDING_REFERENCE'
      AND REJECTION_TYPE = 'PENDING_REFERENCE'

),

eligible_order_items AS (

    SELECT
        quarantined.ORDER_ITEM_ID,
        quarantined.ORDER_ID,
        quarantined.PRODUCT_ID,
        quarantined.QUANTITY,
        quarantined.UNIT_PRICE,
        quarantined.ITEM_DISCOUNT,
        quarantined.ITEM_TAX,

        quarantined.BATCH_ID,
        quarantined.SOURCE_FILE_NAME,
        quarantined.LOADED_AT,
        quarantined.SOURCE_ROW_NUMBER,
        quarantined.INGESTION_RUN_ID

    FROM open_pending_order_items AS quarantined

    INNER JOIN {{ ref('silver_orders') }} AS orders
        ON quarantined.ORDER_ID = orders.ORDER_ID

    INNER JOIN {{ ref('silver_products') }} AS products
        ON quarantined.PRODUCT_ID = products.PRODUCT_ID

)

SELECT *
FROM eligible_order_items
