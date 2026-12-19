{{
    config(
        materialized = 'incremental',
        incremental_strategy = 'merge',
        unique_key = [
            'BATCH_ID',
            'SOURCE_FILE_NAME',
            'SOURCE_ROW_NUMBER',
            'INGESTION_RUN_ID'
        ]
    )
}}

WITH rejected_customers AS (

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
        REJECTION_TYPE

    FROM {{ ref('int_customers_rejected') }}

),

new_quarantine_records AS (

    SELECT
        rejected.*,

        CAST(
            CASE
                WHEN rejected.REJECTION_TYPE = 'PENDING_REFERENCE'
                    THEN 'OPEN'
                ELSE 'CLOSED'
            END
            AS VARCHAR(20)
        ) AS QUARANTINE_STATUS,

        CURRENT_TIMESTAMP()::TIMESTAMP_NTZ AS QUARANTINED_AT

    FROM rejected_customers AS rejected

    {% if is_incremental() %}

    WHERE NOT EXISTS (

        SELECT 1
        FROM {{ this }} AS existing

        WHERE existing.BATCH_ID = rejected.BATCH_ID
          AND existing.SOURCE_FILE_NAME = rejected.SOURCE_FILE_NAME
          AND existing.SOURCE_ROW_NUMBER = rejected.SOURCE_ROW_NUMBER
          AND existing.INGESTION_RUN_ID = rejected.INGESTION_RUN_ID

    )

    {% endif %}

)

SELECT *
FROM new_quarantine_records
