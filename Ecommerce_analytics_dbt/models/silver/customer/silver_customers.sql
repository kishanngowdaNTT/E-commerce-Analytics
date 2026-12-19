
{{
    config(
        materialized = 'incremental',
        incremental_strategy = 'merge',
        unique_key = 'CUSTOMER_ID'
    )
}}

WITH incoming_customers AS (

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

    FROM {{ ref('int_customers_deduplicated') }}

),

eligible_customers AS (

    SELECT
        incoming.*

    FROM incoming_customers AS incoming

    {% if is_incremental() %}

    WHERE NOT EXISTS (

        SELECT 1
        FROM {{ this }} AS existing

        WHERE existing.CUSTOMER_ID = incoming.CUSTOMER_ID

          AND (
              existing.LAST_UPDATED_AT IS NOT NULL
              AND incoming.LAST_UPDATED_AT <= existing.LAST_UPDATED_AT
          )

    )

    {% endif %}

)

SELECT *
FROM eligible_customers
