
SELECT
    o.ORDER_ID,
    o.CUSTOMER_ID
FROM {{ ref('silver_orders') }} o
LEFT JOIN {{ ref('silver_customers') }} c
    ON o.CUSTOMER_ID = c.CUSTOMER_ID
WHERE c.CUSTOMER_ID IS NULL
