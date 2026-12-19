
{{
    config(
        materialized='table'
    )
}}

WITH order_item_fact AS (

    SELECT
        oi.ORDER_ITEM_ID,
        oi.ORDER_ID,
        oi.PRODUCT_ID,

        fo.CUSTOMER_KEY,
        fo.ORDER_DATE_KEY,

        oi.QUANTITY,
        oi.UNIT_PRICE,
        oi.ITEM_DISCOUNT,
        oi.ITEM_TAX,

        oi.QUANTITY * oi.UNIT_PRICE AS GROSS_ITEM_AMOUNT,

        (
            oi.QUANTITY * oi.UNIT_PRICE
            - oi.ITEM_DISCOUNT
            + oi.ITEM_TAX
        ) AS NET_ITEM_AMOUNT

    FROM {{ ref('silver_order_items') }} oi

    INNER JOIN {{ ref('fact_orders') }} fo
        ON oi.ORDER_ID = fo.ORDER_ID

)

SELECT
    ORDER_ITEM_ID,
    ORDER_ID,
    PRODUCT_ID,
    CUSTOMER_KEY,
    ORDER_DATE_KEY,
    QUANTITY,
    UNIT_PRICE,
    ITEM_DISCOUNT,
    ITEM_TAX,
    GROSS_ITEM_AMOUNT,
    NET_ITEM_AMOUNT
FROM order_item_fact
