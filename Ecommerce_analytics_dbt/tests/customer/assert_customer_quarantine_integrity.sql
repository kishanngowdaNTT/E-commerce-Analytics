-- Invalid and duplicate customers are terminal rejections.
-- They must never be OPEN or marked RESOLVED.

SELECT
    CUSTOMER_ID,
    QUARANTINE_STATUS,
    REJECTION_TYPE,
    REJECT_REASON
FROM {{ ref('quarantine_customers') }}
WHERE REJECTION_TYPE IN ('INVALID', 'DUPLICATE')
  AND COALESCE(QUARANTINE_STATUS, '') <> 'CLOSED'
