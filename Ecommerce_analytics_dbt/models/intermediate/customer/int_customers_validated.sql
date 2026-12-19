
WITH source_data AS (

    SELECT *
    FROM {{ ref('stg_customers') }}

),

validation AS (

    SELECT
        s.*,

        COALESCE(
            ARRAY_TO_STRING(
                ARRAY_CONSTRUCT_COMPACT(

                    IFF(
                        s.CUSTOMER_ID IS NULL,
                        'MISSING_CUSTOMER_ID',
                        NULL
                    ),

                    IFF(
                        s.CUSTOMER_NAME IS NULL,
                        'MISSING_CUSTOMER_NAME',
                        NULL
                    ),

                    IFF(
                        s.REGISTRATION_DATE IS NULL,
                        'MISSING_OR_INVALID_REGISTRATION_DATE',
                        NULL
                    ),

                    IFF(
                        s.LAST_UPDATED_AT IS NULL,
                        'MISSING_OR_INVALID_LAST_UPDATED_AT',
                        NULL
                    ),

                    IFF(
                        s.EMAIL IS NOT NULL
                        AND NOT REGEXP_LIKE(
                            s.EMAIL,
                            '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\\.[A-Z]{2,}$',
                            'i'
                        ),
                        'INVALID_EMAIL_FORMAT',
                        NULL
                    ),

                    IFF(
                        EXISTS (
                            SELECT 1
                            FROM {{ source('bronze', 'raw_customers') }} AS raw
                            WHERE raw.BATCH_ID = s.BATCH_ID
                              AND raw.SOURCE_FILE_NAME = s.SOURCE_FILE_NAME
                              AND raw.SOURCE_ROW_NUMBER = s.SOURCE_ROW_NUMBER
                              AND raw.INGESTION_RUN_ID = s.INGESTION_RUN_ID
                              AND NULLIF(TRIM(raw.DATE_OF_BIRTH), '') IS NOT NULL
                              AND TRY_TO_DATE(TRIM(raw.DATE_OF_BIRTH)) IS NULL
                        ),
                        'INVALID_DATE_OF_BIRTH',
                        NULL
                    )

                ),
                '; '
            ),
            ''
        ) AS REJECT_REASON

    FROM source_data AS s

),

standardized AS (

    SELECT
        * REPLACE (

            COALESCE(GENDER, 'UNKNOWN') AS GENDER,
            COALESCE(EMAIL, 'UNKNOWN') AS EMAIL,
            COALESCE(CITY, 'UNKNOWN') AS CITY,
            COALESCE(STATE, 'UNKNOWN') AS STATE,
            COALESCE(POSTAL_CODE, 'UNKNOWN') AS POSTAL_CODE,

            COALESCE(
                PREFERRED_PAYMENT_METHOD,
                'UNKNOWN'
            ) AS PREFERRED_PAYMENT_METHOD

        )

    FROM validation

)

SELECT
    *,

    CASE
        WHEN REJECT_REASON = '' THEN 'VALID'
        ELSE 'INVALID'
    END AS VALIDATION_STATUS

FROM standardized
