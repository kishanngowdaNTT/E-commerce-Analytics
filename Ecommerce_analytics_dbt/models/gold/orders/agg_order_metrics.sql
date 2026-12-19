
{{
    config(
        materialized='table'
    )
}}

WITH order_item_metrics AS (

    SELECT
        ORDER_ID,

        COUNT(DISTINCT ORDER_ITEM_ID) AS TOTAL_ORDER_ITEMS,
        SUM(QUANTITY) AS TOTAL_QUANTITY,

        SUM(GROSS_ITEM_AMOUNT) AS GROSS_ITEM_AMOUNT,
        SUM(ITEM_DISCOUNT) AS ITEM_DISCOUNT_AMOUNT,
        SUM(ITEM_TAX) AS ITEM_TAX_AMOUNT,
        SUM(NET_ITEM_AMOUNT) AS NET_ITEM_AMOUNT

    FROM {{ ref('fact_order_items') }}

    GROUP BY ORDER_ID

),

final AS (

    SELECT
        fo.ORDER_ID,
        fo.CUSTOMER_KEY,
        fo.CUSTOMER_ID,
        fo.ORDER_DATE_KEY,
        fo.ORDER_DATE,

        fo.ORDER_STATUS,
        fo.PAYMENT_STATUS,
        fo.PAYMENT_METHOD,
        fo.ORDER_CHANNEL,

        fo.SHIPPING_CITY,
        fo.SHIPPING_STATE,
        fo.SHIPPING_POSTAL_CODE,

        fo.CURRENCY_CODE,

        fo.SHIPPING_FEE,
        fo.DISCOUNT_AMOUNT,
        fo.TAX_AMOUNT,
        fo.TOTAL_ORDER_AMOUNT,

        COALESCE(oi.TOTAL_ORDER_ITEMS, 0) AS TOTAL_ORDER_ITEMS,
        COALESCE(oi.TOTAL_QUANTITY, 0) AS TOTAL_QUANTITY,

        COALESCE(oi.GROSS_ITEM_AMOUNT, 0) AS GROSS_ITEM_AMOUNT,
        COALESCE(oi.ITEM_DISCOUNT_AMOUNT, 0) AS ITEM_DISCOUNT_AMOUNT,
        COALESCE(oi.ITEM_TAX_AMOUNT, 0) AS ITEM_TAX_AMOUNT,
        COALESCE(oi.NET_ITEM_AMOUNT, 0) AS NET_ITEM_AMOUNT

    FROM {{ ref('fact_orders') }} fo

    LEFT JOIN order_item_metrics oi
        ON fo.ORDER_ID = oi.ORDER_ID

)

SELECT *
FROM final
