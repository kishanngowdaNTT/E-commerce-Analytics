
WITH source_data AS (

    SELECT *
    FROM {{ ref('stg_products') }}

),

validation AS (

    SELECT
        s.*,

        COALESCE(
            ARRAY_TO_STRING(
                ARRAY_CONSTRUCT_COMPACT(

                    IFF(
                        s.PRODUCT_ID IS NULL,
                        'MISSING_PRODUCT_ID',
                        NULL
                    ),

                    IFF(
                        s.PRODUCT_NAME IS NULL,
                        'MISSING_PRODUCT_NAME',
                        NULL
                    ),

                    IFF(
                        s.CATEGORY IS NULL,
                        'MISSING_CATEGORY',
                        NULL
                    ),

                    IFF(
                        s.COST_PRICE IS NULL,
                        'MISSING_OR_INVALID_COST_PRICE',
                        NULL
                    ),

                    IFF(
                        s.COST_PRICE < 0,
                        'NEGATIVE_COST_PRICE',
                        NULL
                    ),

                    IFF(
                        s.SELLING_PRICE IS NULL,
                        'MISSING_OR_INVALID_SELLING_PRICE',
                        NULL
                    ),

                    IFF(
                        s.SELLING_PRICE <= 0,
                        'NON_POSITIVE_SELLING_PRICE',
                        NULL
                    ),

                    IFF(
                        s.LAUNCH_DATE IS NULL,
                        'MISSING_OR_INVALID_LAUNCH_DATE',
                        NULL
                    ),

                    IFF(
                        s.LAST_UPDATED_AT IS NULL,
                        'MISSING_OR_INVALID_LAST_UPDATED_AT',
                        NULL
                    ),

                    IFF(
                        EXISTS (
                            SELECT 1
                            FROM {{ source('bronze', 'raw_products') }} AS raw
                            WHERE raw.BATCH_ID = s.BATCH_ID
                              AND raw.SOURCE_FILE_NAME = s.SOURCE_FILE_NAME
                              AND raw.SOURCE_ROW_NUMBER = s.SOURCE_ROW_NUMBER
                              AND raw.INGESTION_RUN_ID = s.INGESTION_RUN_ID
                              AND NULLIF(TRIM(raw.WARRANTY_MONTHS), '') IS NOT NULL
                              AND NOT REGEXP_LIKE(
                                  TRIM(raw.WARRANTY_MONTHS),
                                  '^[0-9]+$'
                              )
                        ),
                        'INVALID_WARRANTY_MONTHS',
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

            COALESCE(BRAND, 'UNKNOWN') AS BRAND,
            COALESCE(SUB_CATEGORY, 'UNKNOWN') AS SUB_CATEGORY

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
