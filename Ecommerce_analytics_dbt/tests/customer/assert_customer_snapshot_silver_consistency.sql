-- The snapshot is configured to create versions only when CITY or STATE
-- changes. Therefore compare only those tracked attributes here.

SELECT
    s.CUSTOMER_ID,
    s.CITY AS SILVER_CITY,
    snap.CITY AS SNAPSHOT_CITY,
    s.STATE AS SILVER_STATE,
    snap.STATE AS SNAPSHOT_STATE
FROM {{ ref('silver_customers') }} s
LEFT JOIN {{ ref('snap_customers') }} snap
    ON s.CUSTOMER_ID = snap.CUSTOMER_ID
   AND snap.DBT_VALID_TO IS NULL
WHERE
       snap.CUSTOMER_ID IS NULL
    OR s.CITY IS DISTINCT FROM snap.CITY
    OR s.STATE IS DISTINCT FROM snap.STATE
