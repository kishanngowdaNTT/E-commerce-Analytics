
SELECT
    i.ORDER_ITEM_ID,
    i.ORDER_ID,
    i.PRODUCT_ID,
    'MISSING_ORDER' AS ISSUE
FROM {{ ref('fact_order_items') }} i
LEFT JOIN {{ ref('fact_orders') }} o
    ON i.ORDER_ID = o.ORDER_ID
WHERE o.ORDER_ID IS NULL

UNION ALL

SELECT
    i.ORDER_ITEM_ID,
    i.ORDER_ID,
    i.PRODUCT_ID,
    'MISSING_PRODUCT' AS ISSUE
FROM {{ ref('fact_order_items') }} i
LEFT JOIN {{ ref('dim_product') }} p
    ON i.PRODUCT_ID = p.PRODUCT_ID
WHERE p.PRODUCT_ID IS NULL
