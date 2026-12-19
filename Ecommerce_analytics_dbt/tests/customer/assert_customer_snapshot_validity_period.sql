
WITH snapshot_history AS (
    SELECT
        CUSTOMER_ID,
        DBT_VALID_FROM,
        DBT_VALID_TO,
        LAG(DBT_VALID_TO) OVER (
            PARTITION BY CUSTOMER_ID
            ORDER BY DBT_VALID_FROM
        ) AS PREVIOUS_VALID_TO
    FROM {{ ref('snap_customers') }}
)

SELECT *
FROM snapshot_history
WHERE
       DBT_VALID_FROM IS NULL
    OR (
        DBT_VALID_TO IS NOT NULL
        AND DBT_VALID_TO <= DBT_VALID_FROM
    )
    OR (
        PREVIOUS_VALID_TO IS NOT NULL
        AND PREVIOUS_VALID_TO > DBT_VALID_FROM
    )
