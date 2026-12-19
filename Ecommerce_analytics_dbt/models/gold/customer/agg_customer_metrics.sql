
{{
    config(
        materialized='table'
    )
}}

WITH current_customers AS (

    SELECT
        CUSTOMER_KEY,
        CUSTOMER_ID,
        CUSTOMER_NAME,
        CITY,
        STATE
    FROM {{ ref('dim_customer') }}
    WHERE IS_CURRENT = TRUE

),

customer_order_metrics AS (

    SELECT
        CUSTOMER_ID,

        COUNT(DISTINCT ORDER_ID) AS TOTAL_ORDERS,

        SUM(TOTAL_ORDER_AMOUNT) AS TOTAL_ORDER_AMOUNT,

        AVG(TOTAL_ORDER_AMOUNT) AS AVERAGE_ORDER_VALUE,

        MIN(ORDER_DATE) AS FIRST_ORDER_DATE,

        MAX(ORDER_DATE) AS LAST_ORDER_DATE

    FROM {{ ref('silver_orders') }}

    GROUP BY CUSTOMER_ID

),

customer_item_metrics AS (

    SELECT
        o.CUSTOMER_ID,

        COUNT(DISTINCT i.ORDER_ITEM_ID) AS TOTAL_ORDER_ITEMS,

        SUM(i.QUANTITY) AS TOTAL_QUANTITY_PURCHASED

    FROM {{ ref('silver_orders') }} o

    INNER JOIN {{ ref('silver_order_items') }} i
        ON o.ORDER_ID = i.ORDER_ID

    GROUP BY o.CUSTOMER_ID

),

final AS (

    SELECT
        c.CUSTOMER_KEY,
        c.CUSTOMER_ID,
        c.CUSTOMER_NAME,
        c.CITY,
        c.STATE,

        COALESCE(
            o.TOTAL_ORDERS, 0
        ) AS TOTAL_ORDERS,

        COALESCE(
            o.TOTAL_ORDER_AMOUNT, 0
        ) AS TOTAL_ORDER_AMOUNT,

        COALESCE(
            o.AVERAGE_ORDER_VALUE, 0
        ) AS AVERAGE_ORDER_VALUE,

        o.FIRST_ORDER_DATE,
        o.LAST_ORDER_DATE,

        COALESCE(
            i.TOTAL_ORDER_ITEMS, 0
        ) AS TOTAL_ORDER_ITEMS,

        COALESCE(
            i.TOTAL_QUANTITY_PURCHASED, 0
        ) AS TOTAL_QUANTITY_PURCHASED,

        CASE
            WHEN COALESCE(o.TOTAL_ORDERS, 0) = 0
                THEN 'NO ORDERS'

            WHEN COALESCE(i.TOTAL_ORDER_ITEMS, 0) = 0
                THEN 'ORDERS WITHOUT ACCEPTED ITEMS'

            ELSE 'ORDERS WITH ACCEPTED ITEMS'
        END AS CUSTOMER_ORDER_CATEGORY

    FROM current_customers c

    LEFT JOIN customer_order_metrics o
        ON c.CUSTOMER_ID = o.CUSTOMER_ID

    LEFT JOIN customer_item_metrics i
        ON c.CUSTOMER_ID = i.CUSTOMER_ID

)

SELECT *
FROM final
