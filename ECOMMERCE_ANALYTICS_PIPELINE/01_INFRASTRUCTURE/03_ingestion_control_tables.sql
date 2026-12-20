/*=============================================================================
  E-COMMERCE ANALYTICS
  SCRIPT 02: CREATE BRONZE INGESTION CONTROL TABLES

  Uses the infrastructure created by E_setup.ipynb:
    Database : ECOMMERCE_ANALYTICS_DB
    Warehouse: E_COMMERCE_ANALYTICS_WH
    Schema   : BRONZE

  Control design:
    - FILE_LOAD_LOG stores one row per file-load attempt (history is retained).
    - BATCH_CONTROL stores the current orchestration state for one batch.
    - Logical keys are documented; Snowflake standard-table PK/UK constraints
      are informational and are not relied on for enforcement.
=============================================================================*/

USE WAREHOUSE E_COMMERCE_ANALYTICS_WH;
USE DATABASE ECOMMERCE_ANALYTICS_DB;
USE SCHEMA BRONZE;

-- ---------------------------------------------------------------------------
-- 1. File-level execution history.
--    One row per attempt, so retries do not overwrite prior failures.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG (
    LOAD_ATTEMPT_ID       VARCHAR(100)  NOT NULL,
    BATCH_ID              VARCHAR(50)   NOT NULL,
    SOURCE_NAME           VARCHAR(50)   NOT NULL,
    FILE_NAME             VARCHAR(500)  NOT NULL,
    STAGE_NAME            VARCHAR(250)  NOT NULL,

    LOAD_STATUS           VARCHAR(30)   NOT NULL,
    ROWS_PARSED           NUMBER(38,0),
    ROWS_LOADED           NUMBER(38,0),

    QUERY_ID              VARCHAR(100),
    ERROR_CODE            VARCHAR(100),
    ERROR_STATE           VARCHAR(100),
    ERROR_MESSAGE         VARCHAR(5000),

    STARTED_AT            TIMESTAMP_NTZ NOT NULL DEFAULT CURRENT_TIMESTAMP(),
    COMPLETED_AT          TIMESTAMP_NTZ,
    CREATED_AT            TIMESTAMP_NTZ NOT NULL DEFAULT CURRENT_TIMESTAMP()
);

-- Add explicit run lineage for exact task-graph-to-file-attempt correlation.
ALTER TABLE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
    ADD COLUMN IF NOT EXISTS PIPELINE_RUN_ID VARCHAR(100);

-- ---------------------------------------------------------------------------
-- 2. Batch-level orchestration state.
--    One logical row per BATCH_ID. The controller will MERGE/update this row.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL (
    BATCH_ID              VARCHAR(50)   NOT NULL,
    BATCH_STATUS          VARCHAR(40)   NOT NULL,

    CUSTOMER_STATUS       VARCHAR(30)   NOT NULL DEFAULT 'PENDING',
    PRODUCT_STATUS        VARCHAR(30)   NOT NULL DEFAULT 'PENDING',
    ORDER_STATUS          VARCHAR(30)   NOT NULL DEFAULT 'PENDING',
    ORDER_ITEM_STATUS     VARCHAR(30)   NOT NULL DEFAULT 'PENDING',

    INGESTION_RUN_ID      VARCHAR(100),
    STARTED_AT            TIMESTAMP_NTZ,
    COMPLETED_AT          TIMESTAMP_NTZ,
    LAST_ERROR_MESSAGE    VARCHAR(5000),

    CREATED_AT            TIMESTAMP_NTZ NOT NULL DEFAULT CURRENT_TIMESTAMP(),
    UPDATED_AT            TIMESTAMP_NTZ NOT NULL DEFAULT CURRENT_TIMESTAMP()
);

-- ---------------------------------------------------------------------------
-- 3. Verify the control tables and their columns.
-- ---------------------------------------------------------------------------
SHOW TABLES LIKE '%CONTROL%' IN SCHEMA ECOMMERCE_ANALYTICS_DB.BRONZE;
SHOW TABLES LIKE '%LOAD_LOG%' IN SCHEMA ECOMMERCE_ANALYTICS_DB.BRONZE;

DESC TABLE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG;
DESC TABLE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL;
