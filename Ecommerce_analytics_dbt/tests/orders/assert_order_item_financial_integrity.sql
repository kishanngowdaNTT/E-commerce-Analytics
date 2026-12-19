
SELECT
    ORDER_ITEM_ID,
    QUANTITY,
    UNIT_PRICE,
    ITEM_DISCOUNT,
    ITEM_TAX
FROM {{ ref('silver_order_items') }}
WHERE
       QUANTITY <= 0
    OR UNIT_PRICE < 0
    OR ITEM_DISCOUNT < 0
    OR ITEM_TAX < 0
