-- Invalid and duplicate products are terminal rejections.
-- They must never be OPEN or marked RESOLVED.

SELECT
    PRODUCT_ID,
    QUARANTINE_STATUS,
    REJECTION_TYPE,
    REJECT_REASON
FROM {{ ref('quarantine_products') }}
WHERE REJECTION_TYPE IN ('INVALID', 'DUPLICATE')
  AND COALESCE(QUARANTINE_STATUS, '') <> 'CLOSED'
