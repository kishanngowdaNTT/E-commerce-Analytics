
WITH silver_customers AS (
    SELECT CUSTOMER_ID
    FROM {{ ref('silver_customers') }}
),

gold_customers AS (
    SELECT CUSTOMER_ID
    FROM {{ ref('dim_customer') }}
)

SELECT
    'MISSING_IN_GOLD' AS ISSUE,
    s.CUSTOMER_ID
FROM silver_customers s
LEFT JOIN gold_customers g
    ON s.CUSTOMER_ID = g.CUSTOMER_ID
WHERE g.CUSTOMER_ID IS NULL

UNION ALL

SELECT
    'UNEXPECTED_IN_GOLD' AS ISSUE,
    g.CUSTOMER_ID
FROM gold_customers g
LEFT JOIN silver_customers s
    ON g.CUSTOMER_ID = s.CUSTOMER_ID
WHERE s.CUSTOMER_ID IS NULL
