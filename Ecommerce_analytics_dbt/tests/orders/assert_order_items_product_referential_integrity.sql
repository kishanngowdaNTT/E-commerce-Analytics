
SELECT
    i.ORDER_ITEM_ID,
    i.PRODUCT_ID
FROM {{ ref('silver_order_items') }} i
LEFT JOIN {{ ref('silver_products') }} p
    ON i.PRODUCT_ID = p.PRODUCT_ID
WHERE p.PRODUCT_ID IS NULL
