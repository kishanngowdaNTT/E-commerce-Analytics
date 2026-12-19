-- A pending order item must not remain OPEN after that exact source row
-- has been successfully inserted into Silver. Match source identity,
-- not ORDER_ITEM_ID alone, because duplicate rows legitimately share the key.

SELECT
    q.ORDER_ITEM_ID,
    q.REJECTION_TYPE,
    q.REJECT_REASON,
    q.QUARANTINE_STATUS,
    'OPEN_PENDING_SOURCE_ROW_ALREADY_IN_SILVER' AS ISSUE
FROM {{ ref('quarantine_order_items') }} q
INNER JOIN {{ ref('silver_order_items') }} i
    ON q.BATCH_ID = i.BATCH_ID
   AND q.SOURCE_FILE_NAME = i.SOURCE_FILE_NAME
   AND q.SOURCE_ROW_NUMBER = i.SOURCE_ROW_NUMBER
   AND q.INGESTION_RUN_ID = i.INGESTION_RUN_ID
WHERE q.QUARANTINE_STATUS = 'OPEN'
  AND q.VALIDATION_STATUS = 'PENDING_REFERENCE'
  AND q.REJECTION_TYPE = 'PENDING_REFERENCE'
