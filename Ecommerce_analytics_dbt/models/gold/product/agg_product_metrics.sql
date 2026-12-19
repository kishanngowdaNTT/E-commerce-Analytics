
{{
    config(
        materialized='table'
    )
}}

WITH product_item_metrics AS (

    SELECT
        oi.PRODUCT_ID,

        COUNT(DISTINCT o.ORDER_ID) AS TOTAL_ORDERS,

        COUNT(DISTINCT oi.ORDER_ITEM_ID) AS TOTAL_ORDER_ITEMS,

        SUM(oi.QUANTITY) AS TOTAL_UNITS_SOLD,

        SUM(
            oi.QUANTITY * oi.UNIT_PRICE
        ) AS TOTAL_GROSS_SALES,

        SUM(oi.ITEM_DISCOUNT) AS TOTAL_DISCOUNT_AMOUNT,

        SUM(oi.ITEM_TAX) AS TOTAL_TAX_AMOUNT,

        SUM(
            oi.QUANTITY * oi.UNIT_PRICE
            - oi.ITEM_DISCOUNT
            + oi.ITEM_TAX
        ) AS TOTAL_NET_SALES,

        SUM(
            oi.QUANTITY * oi.UNIT_PRICE
        ) / NULLIF(SUM(oi.QUANTITY), 0)
            AS AVERAGE_SELLING_PRICE,

        COUNT(DISTINCT o.CUSTOMER_ID) AS TOTAL_CUSTOMERS,

        MIN(o.ORDER_DATE) AS FIRST_SALE_DATE,

        MAX(o.ORDER_DATE) AS LAST_SALE_DATE

    FROM {{ ref('silver_order_items') }} oi

    INNER JOIN {{ ref('silver_orders') }} o
        ON oi.ORDER_ID = o.ORDER_ID

    GROUP BY oi.PRODUCT_ID

),

final AS (

    SELECT
        p.PRODUCT_ID,
        p.PRODUCT_NAME,
        p.BRAND,
        p.CATEGORY,
        p.SUB_CATEGORY,

        COALESCE(m.TOTAL_ORDERS, 0) AS TOTAL_ORDERS,

        COALESCE(m.TOTAL_ORDER_ITEMS, 0) AS TOTAL_ORDER_ITEMS,

        COALESCE(m.TOTAL_UNITS_SOLD, 0) AS TOTAL_UNITS_SOLD,

        COALESCE(m.TOTAL_GROSS_SALES, 0) AS TOTAL_GROSS_SALES,

        COALESCE(m.TOTAL_DISCOUNT_AMOUNT, 0) AS TOTAL_DISCOUNT_AMOUNT,

        COALESCE(m.TOTAL_TAX_AMOUNT, 0) AS TOTAL_TAX_AMOUNT,

        COALESCE(m.TOTAL_NET_SALES, 0) AS TOTAL_NET_SALES,

        COALESCE(m.AVERAGE_SELLING_PRICE, 0) AS AVERAGE_SELLING_PRICE,

        COALESCE(m.TOTAL_CUSTOMERS, 0) AS TOTAL_CUSTOMERS,

        m.FIRST_SALE_DATE,

        m.LAST_SALE_DATE

    FROM {{ ref('dim_product') }} p

    LEFT JOIN product_item_metrics m
        ON p.PRODUCT_ID = m.PRODUCT_ID

)

SELECT *
FROM final
