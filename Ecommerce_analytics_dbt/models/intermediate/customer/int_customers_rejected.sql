
WITH invalid_customers AS (

    SELECT
        CUSTOMER_ID,
        CUSTOMER_NAME,
        GENDER,
        DATE_OF_BIRTH,
        EMAIL,
        CITY,
        STATE,
        POSTAL_CODE,
        REGISTRATION_DATE,
        PREFERRED_PAYMENT_METHOD,
        LAST_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID,

        REJECT_REASON,
        VALIDATION_STATUS,

        'INVALID' AS REJECTION_TYPE

    FROM {{ ref('int_customers_validated') }}

    WHERE VALIDATION_STATUS = 'INVALID'

),

duplicate_customers AS (

    SELECT
        CUSTOMER_ID,
        CUSTOMER_NAME,
        GENDER,
        DATE_OF_BIRTH,
        EMAIL,
        CITY,
        STATE,
        POSTAL_CODE,
        REGISTRATION_DATE,
        PREFERRED_PAYMENT_METHOD,
        LAST_UPDATED_AT,

        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID,

        'DUPLICATE_CUSTOMER_ID_IN_BATCH' AS REJECT_REASON,
        'VALID' AS VALIDATION_STATUS,

        'DUPLICATE' AS REJECTION_TYPE

    FROM {{ ref('int_customers_ranked') }}

    WHERE ROW_NUM > 1

)

SELECT *
FROM invalid_customers

UNION ALL BY NAME

SELECT *
FROM duplicate_customers
