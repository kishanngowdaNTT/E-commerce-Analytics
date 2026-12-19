-- Compare only attributes tracked by the snapshot check strategy.
-- Expected after BATCH_002: 43 snapshot rows, 40 current rows.
WITH current_silver AS (
    SELECT CUSTOMER_ID, CITY, STATE
    FROM {{ ref('silver_customers') }}
),
current_snapshot AS (
    SELECT CUSTOMER_ID, CITY, STATE
    FROM {{ ref('snap_customers') }}
    WHERE DBT_VALID_TO IS NULL
)
SELECT s.CUSTOMER_ID
FROM current_silver s
LEFT JOIN current_snapshot h
    ON s.CUSTOMER_ID = h.CUSTOMER_ID
WHERE h.CUSTOMER_ID IS NULL
   OR COALESCE(s.CITY, '') <> COALESCE(h.CITY, '')
   OR COALESCE(s.STATE, '') <> COALESCE(h.STATE, '')
