/*=============================================================================
  E-COMMERCE ANALYTICS
  SCRIPT 04: MASTER BRONZE INGESTION PROCEDURE (SQL ONLY)

  Infrastructure:
    DATABASE  : ECOMMERCE_ANALYTICS_DB
    WAREHOUSE : E_COMMERCE_ANALYTICS_WH
    SCHEMA    : BRONZE

  Prerequisites:
    - Script 01: RAW_CUSTOMERS, RAW_PRODUCTS, RAW_ORDERS, RAW_ORDER_ITEMS
    - Script 02: FILE_LOAD_LOG, BATCH_CONTROL
    - Script 03: SP_LOAD_CUSTOMERS, SP_LOAD_PRODUCTS,
                 SP_LOAD_ORDERS, SP_LOAD_ORDER_ITEMS

  This procedure is the single entry point for one batch.
  It calls the four source procedures sequentially and collects their VARIANT
  results. Each source procedure independently checks its own stage/file.

  Batch outcome:
    BRONZE_COMPLETED  - all four modules loaded or were already loaded.
    BRONZE_INCOMPLETE - at least one expected file was missing.
    BRONZE_FAILED     - at least one source procedure reported a failure,
                        or the master procedure encountered an exception.

  This script creates the procedure only. It does NOT create a Snowflake Task.
  The Task will be created in Script 05 with a fixed batch ID in its SQL body.
=============================================================================*/

USE WAREHOUSE E_COMMERCE_ANALYTICS_WH;
USE DATABASE ECOMMERCE_ANALYTICS_DB;
USE SCHEMA BRONZE;

CREATE OR REPLACE PROCEDURE
    ECOMMERCE_ANALYTICS_DB.BRONZE.SP_BRONZE_INGESTION(P_BATCH_ID VARCHAR)
RETURNS VARIANT
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
DECLARE
    V_MASTER_RUN_ID       VARCHAR(100);

    V_CUSTOMER_RESULT     VARIANT;
    V_PRODUCT_RESULT      VARIANT;
    V_ORDER_RESULT        VARIANT;
    V_ORDER_ITEM_RESULT   VARIANT;

    V_CUSTOMER_STATUS     VARCHAR(100);
    V_PRODUCT_STATUS      VARCHAR(100);
    V_ORDER_STATUS        VARCHAR(100);
    V_ORDER_ITEM_STATUS   VARCHAR(100);

    V_BATCH_STATUS        VARCHAR(40);
    V_ERROR_MESSAGE       VARCHAR(5000);
BEGIN
    -- 1. Validate the requested batch before invoking any source procedure.
    IF (P_BATCH_ID IS NULL OR NOT REGEXP_LIKE(P_BATCH_ID, '^BATCH_[0-9][0-9][0-9]$')) THEN
        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'status', 'FAILED',
            'message', 'Invalid BATCH_ID. Expected format: BATCH_001.'
        );
    END IF;

    V_MASTER_RUN_ID := UUID_STRING();

    -- 2. Initialize or refresh the batch-level control record.
    MERGE INTO ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL T
    USING (SELECT :P_BATCH_ID AS BATCH_ID) S
       ON T.BATCH_ID = S.BATCH_ID
    WHEN MATCHED THEN UPDATE SET
        T.BATCH_STATUS = 'BRONZE_RUNNING',
        T.INGESTION_RUN_ID = :V_MASTER_RUN_ID,
        T.STARTED_AT = CURRENT_TIMESTAMP(),
        T.COMPLETED_AT = NULL,
        T.LAST_ERROR_MESSAGE = NULL,
        T.UPDATED_AT = CURRENT_TIMESTAMP()
    WHEN NOT MATCHED THEN INSERT
        (BATCH_ID, BATCH_STATUS,
         CUSTOMER_STATUS, PRODUCT_STATUS, ORDER_STATUS, ORDER_ITEM_STATUS,
         INGESTION_RUN_ID, STARTED_AT, CREATED_AT, UPDATED_AT)
    VALUES
        (:P_BATCH_ID, 'BRONZE_RUNNING',
         'PENDING', 'PENDING', 'PENDING', 'PENDING',
         :V_MASTER_RUN_ID, CURRENT_TIMESTAMP(),
         CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());

    -- Reset module statuses for this orchestration attempt.
    -- The individual procedures will set their own status to RUNNING,
    -- SUCCESS, SKIPPED, or FAILED.
    UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
       SET CUSTOMER_STATUS = 'PENDING',
           PRODUCT_STATUS = 'PENDING',
           ORDER_STATUS = 'PENDING',
           ORDER_ITEM_STATUS = 'PENDING',
           UPDATED_AT = CURRENT_TIMESTAMP()
     WHERE BATCH_ID = :P_BATCH_ID;

    -- 3. Call each source procedure sequentially and capture its VARIANT result.
    CALL ECOMMERCE_ANALYTICS_DB.BRONZE.SP_LOAD_CUSTOMERS(:P_BATCH_ID)
        INTO :V_CUSTOMER_RESULT;

    CALL ECOMMERCE_ANALYTICS_DB.BRONZE.SP_LOAD_PRODUCTS(:P_BATCH_ID)
        INTO :V_PRODUCT_RESULT;

    CALL ECOMMERCE_ANALYTICS_DB.BRONZE.SP_LOAD_ORDERS(:P_BATCH_ID)
        INTO :V_ORDER_RESULT;

    CALL ECOMMERCE_ANALYTICS_DB.BRONZE.SP_LOAD_ORDER_ITEMS(:P_BATCH_ID)
        INTO :V_ORDER_ITEM_RESULT;

    -- 4. Extract the status returned by each source procedure.
    V_CUSTOMER_STATUS := GET(V_CUSTOMER_RESULT, 'status')::VARCHAR;
    V_PRODUCT_STATUS := GET(V_PRODUCT_RESULT, 'status')::VARCHAR;
    V_ORDER_STATUS := GET(V_ORDER_RESULT, 'status')::VARCHAR;
    V_ORDER_ITEM_STATUS := GET(V_ORDER_ITEM_RESULT, 'status')::VARCHAR;

    -- 5. Determine the overall batch outcome.
    -- A missing file is INCOMPLETE, not successful.
    -- A returned FAILED status makes the batch FAILED.
    IF (
        V_CUSTOMER_STATUS = 'FAILED'
        OR V_PRODUCT_STATUS = 'FAILED'
        OR V_ORDER_STATUS = 'FAILED'
        OR V_ORDER_ITEM_STATUS = 'FAILED'
    ) THEN
        V_BATCH_STATUS := 'BRONZE_FAILED';
        V_ERROR_MESSAGE := 'One or more source procedures failed. Review FILE_LOAD_LOG and the returned module results.';

    ELSEIF (
        V_CUSTOMER_STATUS = 'SKIPPED_MISSING_FILE'
        OR V_PRODUCT_STATUS = 'SKIPPED_MISSING_FILE'
        OR V_ORDER_STATUS = 'SKIPPED_MISSING_FILE'
        OR V_ORDER_ITEM_STATUS = 'SKIPPED_MISSING_FILE'
    ) THEN
        V_BATCH_STATUS := 'BRONZE_INCOMPLETE';
        V_ERROR_MESSAGE := 'One or more expected source files were not found in their stages. Upload missing files and rerun this batch.';

    ELSEIF (
        V_CUSTOMER_STATUS IN ('SUCCESS', 'ALREADY_LOADED', 'ALREADY_LOADED_BY_COPY_HISTORY')
        AND V_PRODUCT_STATUS IN ('SUCCESS', 'ALREADY_LOADED', 'ALREADY_LOADED_BY_COPY_HISTORY')
        AND V_ORDER_STATUS IN ('SUCCESS', 'ALREADY_LOADED', 'ALREADY_LOADED_BY_COPY_HISTORY')
        AND V_ORDER_ITEM_STATUS IN ('SUCCESS', 'ALREADY_LOADED', 'ALREADY_LOADED_BY_COPY_HISTORY')
    ) THEN
        V_BATCH_STATUS := 'BRONZE_COMPLETED';
        V_ERROR_MESSAGE := NULL;

    ELSE
        V_BATCH_STATUS := 'BRONZE_FAILED';
        V_ERROR_MESSAGE := 'Unexpected source-procedure status. Review the returned module results and FILE_LOAD_LOG.';
    END IF;

    -- 6. Persist the final batch status and module outcomes.
    UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
       SET BATCH_STATUS = :V_BATCH_STATUS,
           CUSTOMER_STATUS = COALESCE(:V_CUSTOMER_STATUS, 'FAILED'),
           PRODUCT_STATUS = COALESCE(:V_PRODUCT_STATUS, 'FAILED'),
           ORDER_STATUS = COALESCE(:V_ORDER_STATUS, 'FAILED'),
           ORDER_ITEM_STATUS = COALESCE(:V_ORDER_ITEM_STATUS, 'FAILED'),
           INGESTION_RUN_ID = :V_MASTER_RUN_ID,
           LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
           COMPLETED_AT = CURRENT_TIMESTAMP(),
           UPDATED_AT = CURRENT_TIMESTAMP()
     WHERE BATCH_ID = :P_BATCH_ID;

    -- 7. Return a detailed execution summary to the caller / Snowflake Task.
    RETURN OBJECT_CONSTRUCT(
        'batch_id', P_BATCH_ID,
        'master_run_id', V_MASTER_RUN_ID,
        'batch_status', V_BATCH_STATUS,
        'message', V_ERROR_MESSAGE,
        'modules', OBJECT_CONSTRUCT(
            'customers', V_CUSTOMER_RESULT,
            'products', V_PRODUCT_RESULT,
            'orders', V_ORDER_RESULT,
            'order_items', V_ORDER_ITEM_RESULT
        )
    );

EXCEPTION
    WHEN OTHER THEN
        V_ERROR_MESSAGE := SQLERRM;

        -- Preserve a failed batch state if the batch-control row exists.
        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET BATCH_STATUS = 'BRONZE_FAILED',
               LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
               INGESTION_RUN_ID = COALESCE(:V_MASTER_RUN_ID, INGESTION_RUN_ID),
               COMPLETED_AT = CURRENT_TIMESTAMP(),
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'master_run_id', V_MASTER_RUN_ID,
            'batch_status', 'BRONZE_FAILED',
            'error_message', V_ERROR_MESSAGE,
            'customer_result', V_CUSTOMER_RESULT,
            'product_result', V_PRODUCT_RESULT,
            'order_result', V_ORDER_RESULT,
            'order_item_result', V_ORDER_ITEM_RESULT
        );
END;
$$;

-- ---------------------------------------------------------------------------
-- Verify that the master procedure exists.
-- ---------------------------------------------------------------------------
SHOW PROCEDURES LIKE 'SP_BRONZE_INGESTION'
    IN SCHEMA ECOMMERCE_ANALYTICS_DB.BRONZE;

-- Do not execute the master procedure until Script 03 has compiled and
-- the intended batch files have been uploaded to their four stages.
