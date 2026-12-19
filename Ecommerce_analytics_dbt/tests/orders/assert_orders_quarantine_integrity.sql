
SELECT
    q.ORDER_ID,
    q.REJECTION_TYPE,
    q.REJECT_REASON,
    q.QUARANTINE_STATUS
FROM {{ ref('quarantine_orders') }} q
INNER JOIN {{ ref('silver_orders') }} s
    ON q.ORDER_ID = s.ORDER_ID
WHERE q.QUARANTINE_STATUS = 'OPEN'
