
SELECT
    q.PRODUCT_ID,
    q.QUARANTINE_STATUS,
    q.REJECTION_TYPE,
    q.REJECT_REASON
FROM {{ ref('quarantine_products') }} q
INNER JOIN {{ ref('silver_products') }} s
    ON q.PRODUCT_ID = s.PRODUCT_ID
WHERE
    q.QUARANTINE_STATUS = 'OPEN'
    AND q.REJECTION_TYPE = 'INVALID'
