
SELECT
    i.ORDER_ITEM_ID,
    i.ORDER_ID
FROM {{ ref('silver_order_items') }} i
LEFT JOIN {{ ref('silver_orders') }} o
    ON i.ORDER_ID = o.ORDER_ID
WHERE o.ORDER_ID IS NULL
