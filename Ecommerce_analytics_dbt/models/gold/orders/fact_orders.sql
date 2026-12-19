
{{
    config(
        materialized='table'
    )
}}

WITH order_fact AS (

    SELECT
        o.ORDER_ID,

        c.CUSTOMER_KEY,
        o.CUSTOMER_ID,

        d.DATE_KEY AS ORDER_DATE_KEY,
        o.ORDER_DATE,

        o.ORDER_STATUS,
        o.PAYMENT_STATUS,
        o.PAYMENT_METHOD,

        o.SHIPPING_CITY,
        o.SHIPPING_STATE,
        o.SHIPPING_POSTAL_CODE,

        o.SHIPPING_FEE,
        o.DISCOUNT_AMOUNT,
        o.ORDER_CHANNEL,
        o.TAX_AMOUNT,
        o.TOTAL_ORDER_AMOUNT,
        o.CURRENCY_CODE,

        o.ORDER_UPDATED_AT

    FROM {{ ref('silver_orders') }} o

    INNER JOIN {{ ref('dim_customer') }} c
        ON o.CUSTOMER_ID = c.CUSTOMER_ID
        AND c.IS_CURRENT = TRUE

    LEFT JOIN {{ ref('dim_date') }} d
        ON o.ORDER_DATE = d.FULL_DATE

)

SELECT *
FROM order_fact
