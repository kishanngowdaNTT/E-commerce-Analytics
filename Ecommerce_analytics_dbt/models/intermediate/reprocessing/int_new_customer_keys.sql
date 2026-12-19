
WITH current_batch_customers AS (

    SELECT DISTINCT
        CUSTOMER_ID,
        BATCH_ID
    FROM {{ ref('int_customers_deduplicated') }}
    WHERE CUSTOMER_ID IS NOT NULL

),

available_customer_keys AS (

    SELECT
        incoming.CUSTOMER_ID,
        incoming.BATCH_ID AS AVAILABLE_IN_BATCH

    FROM current_batch_customers AS incoming

    INNER JOIN {{ ref('silver_customers') }} AS silver
        ON incoming.CUSTOMER_ID = silver.CUSTOMER_ID

)

SELECT
    CUSTOMER_ID,
    AVAILABLE_IN_BATCH
FROM available_customer_keys
