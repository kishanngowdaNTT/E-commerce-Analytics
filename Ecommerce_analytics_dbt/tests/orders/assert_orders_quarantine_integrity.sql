-- A pending order must not remain OPEN after that exact source row
-- has been successfully inserted into Silver. Match source identity,
-- not ORDER_ID alone, because duplicate rows legitimately share ORDER_ID.

SELECT
    q.ORDER_ID,
    q.REJECTION_TYPE,
    q.REJECT_REASON,
    q.QUARANTINE_STATUS,
    'OPEN_PENDING_SOURCE_ROW_ALREADY_IN_SILVER' AS ISSUE
FROM {{ ref('quarantine_orders') }} q
INNER JOIN {{ ref('silver_orders') }} s
    ON q.BATCH_ID = s.BATCH_ID
   AND q.SOURCE_FILE_NAME = s.SOURCE_FILE_NAME
   AND q.SOURCE_ROW_NUMBER = s.SOURCE_ROW_NUMBER
   AND q.INGESTION_RUN_ID = s.INGESTION_RUN_ID
WHERE q.QUARANTINE_STATUS = 'OPEN'
  AND q.VALIDATION_STATUS = 'PENDING_REFERENCE'
  AND q.REJECTION_TYPE = 'PENDING_REFERENCE'
