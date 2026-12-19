
WITH valid_customers AS (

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
        INGESTION_RUN_ID

    FROM {{ ref('int_customers_validated') }}

    WHERE VALIDATION_STATUS = 'VALID'

),

ranked_customers AS (

    SELECT
        *,

        ROW_NUMBER() OVER (
            PARTITION BY CUSTOMER_ID
            ORDER BY
                LAST_UPDATED_AT DESC NULLS LAST,
                LOADED_AT DESC NULLS LAST,
                SOURCE_ROW_NUMBER DESC NULLS LAST
        ) AS ROW_NUM

    FROM valid_customers

)

SELECT *
FROM ranked_customers
