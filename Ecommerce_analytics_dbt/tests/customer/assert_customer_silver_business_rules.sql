
SELECT
    CUSTOMER_ID,
    CUSTOMER_NAME,
    EMAIL,
    REGISTRATION_DATE,
    LAST_UPDATED_AT
FROM {{ ref('silver_customers') }}
WHERE
       CUSTOMER_ID IS NULL
    OR TRIM(CUSTOMER_ID) = ''
    OR CUSTOMER_NAME IS NULL
    OR TRIM(CUSTOMER_NAME) = ''
    OR REGISTRATION_DATE IS NULL
    OR LAST_UPDATED_AT IS NULL
    OR (
        EMAIL IS NOT NULL
        AND UPPER(TRIM(EMAIL)) <> 'UNKNOWN'
        AND NOT REGEXP_LIKE(
            TRIM(EMAIL),
            '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'
        )
    )
