
SELECT
    q.ORDER_ITEM_ID,
    q.REJECTION_TYPE,
    q.REJECT_REASON,
    q.QUARANTINE_STATUS
FROM {{ ref('quarantine_order_items') }} q
INNER JOIN {{ ref('silver_order_items') }} i
    ON q.ORDER_ITEM_ID = i.ORDER_ITEM_ID
WHERE q.QUARANTINE_STATUS = 'OPEN'
