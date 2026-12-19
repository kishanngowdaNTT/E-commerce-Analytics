-- Invalid and duplicate order items are terminal rejections.
-- Pending-reference order items may be OPEN or RESOLVED only.

SELECT
    ORDER_ITEM_ID,
    REJECTION_TYPE,
    REJECT_REASON,
    QUARANTINE_STATUS
FROM {{ ref('quarantine_order_items') }}
WHERE
       (
           REJECTION_TYPE IN ('INVALID', 'DUPLICATE')
           AND COALESCE(QUARANTINE_STATUS, '') <> 'CLOSED'
       )
    OR (
           REJECTION_TYPE = 'PENDING_REFERENCE'
           AND COALESCE(QUARANTINE_STATUS, '') NOT IN ('OPEN', 'RESOLVED')
       )
    OR REJECTION_TYPE NOT IN ('INVALID', 'DUPLICATE', 'PENDING_REFERENCE')
