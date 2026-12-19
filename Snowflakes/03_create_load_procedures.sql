/*=============================================================================
  E-COMMERCE ANALYTICS
  SCRIPT 03 (CORRECTED V2): FOUR BRONZE FILE-LOADING PROCEDURES (SQL ONLY)

  Existing infrastructure from E_setup.ipynb:
    DATABASE  : ECOMMERCE_ANALYTICS_DB
    WAREHOUSE : E_COMMERCE_ANALYTICS_WH
    SCHEMA    : BRONZE
    STAGES    : CUSTOMER_STAGE, PRODUCT_STAGE, ORDERS_STAGE,
                ORDER_ITEMS_STAGE

  Assumes Scripts 01 and 02 have already been executed.

  File convention:
    BATCH_001 -> customers_001.csv, products_001.csv,
                 orders_001.csv, order_items_001.csv
    BATCH_002 -> customers_002.csv, products_002.csv,
                 orders_002.csv, order_items_002.csv

  Creates FOUR independent procedures. The master procedure is Script 04.

  IMPORTANT CORRECTION:
    Snowflake SQL stored procedures cannot execute LIST as a dynamic SQL
    statement. This corrected version removes the LIST checks and executes
    COPY directly against the exact expected filename. A missing file or
    other COPY error is captured in FILE_LOAD_LOG as FAILED. For this first
    complete-batch test, upload all four files before calling the master.
    COPY result columns are referenced using their exact quoted lowercase names.
    Missing-file SKIPPED handling can be added later using a supported
    directory-table approach if partial-batch ingestion is required.
=============================================================================*/

USE WAREHOUSE E_COMMERCE_ANALYTICS_WH;
USE DATABASE ECOMMERCE_ANALYTICS_DB;
USE SCHEMA BRONZE;

-- Keep the notebook's PARSE_HEADER=TRUE file format unchanged.
-- This separate format skips the header for positional COPY transformation.
CREATE OR REPLACE FILE FORMAT
    ECOMMERCE_ANALYTICS_DB.BRONZE.ECOMMERCE_CSV_LOAD_FORMAT
    TYPE = CSV
    FIELD_DELIMITER = ','
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    SKIP_HEADER = 1
    ERROR_ON_COLUMN_COUNT_MISMATCH = FALSE
    EMPTY_FIELD_AS_NULL = TRUE
    NULL_IF = ('NULL', 'null');


-- ===========================================================================
-- SP_LOAD_CUSTOMERS
-- Source : CUSTOMERS
-- Stage  : CUSTOMER_STAGE
-- Target : RAW_CUSTOMERS
-- ===========================================================================
CREATE OR REPLACE PROCEDURE
    ECOMMERCE_ANALYTICS_DB.BRONZE.SP_LOAD_CUSTOMERS(P_BATCH_ID VARCHAR)
RETURNS VARIANT
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
DECLARE
    V_BATCH_NUMBER       VARCHAR(3);
    V_FILE_NAME          VARCHAR(500);
    V_RUN_ID             VARCHAR(100);
    V_ATTEMPT_ID         VARCHAR(100);

    V_PRIOR_SUCCESS      NUMBER DEFAULT 0;
    V_COPY_SQL           VARCHAR;
    V_COPY_QUERY_ID      VARCHAR;
    V_COPY_STATUS        VARCHAR;
    V_ROWS_PARSED        NUMBER DEFAULT 0;
    V_ROWS_LOADED        NUMBER DEFAULT 0;

    V_ERROR_MESSAGE      VARCHAR(5000);
    V_ERROR_CODE         VARCHAR(100);
    V_ERROR_STATE        VARCHAR(100);
BEGIN
    -- 1. Validate batch identifier before deriving a filename.
    IF (P_BATCH_ID IS NULL OR NOT REGEXP_LIKE(P_BATCH_ID, '^BATCH_[0-9][0-9][0-9]$')) THEN
        RETURN OBJECT_CONSTRUCT(
            'source_name', 'CUSTOMERS',
            'status', 'FAILED',
            'message', 'Invalid BATCH_ID. Expected format: BATCH_001.'
        );
    END IF;

    V_BATCH_NUMBER := RIGHT(P_BATCH_ID, 3);
    V_FILE_NAME := 'customers_' || V_BATCH_NUMBER || '.csv';
    V_RUN_ID := UUID_STRING();
    V_ATTEMPT_ID := UUID_STRING();

    -- 2. Ensure a batch-control row exists.
    MERGE INTO ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL T
    USING (SELECT :P_BATCH_ID AS BATCH_ID) S
       ON T.BATCH_ID = S.BATCH_ID
    WHEN MATCHED THEN UPDATE SET
        T.BATCH_STATUS = 'BRONZE_RUNNING',
        T.INGESTION_RUN_ID = :V_RUN_ID,
        T.STARTED_AT = COALESCE(T.STARTED_AT, CURRENT_TIMESTAMP()),
        T.UPDATED_AT = CURRENT_TIMESTAMP()
    WHEN NOT MATCHED THEN INSERT
        (BATCH_ID, BATCH_STATUS, CUSTOMER_STATUS, INGESTION_RUN_ID,
         STARTED_AT, CREATED_AT, UPDATED_AT)
    VALUES
        (:P_BATCH_ID, 'BRONZE_RUNNING', 'PENDING', :V_RUN_ID,
         CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());

    -- 3. Do not load a file that has already completed successfully.
    SELECT COUNT(*)
      INTO :V_PRIOR_SUCCESS
      FROM ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
     WHERE BATCH_ID = :P_BATCH_ID
       AND SOURCE_NAME = 'CUSTOMERS'
       AND FILE_NAME = :V_FILE_NAME
       AND LOAD_STATUS = 'SUCCESS';

    IF (V_PRIOR_SUCCESS > 0) THEN
        INSERT INTO ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
            (LOAD_ATTEMPT_ID, BATCH_ID, SOURCE_NAME, FILE_NAME, STAGE_NAME,
             LOAD_STATUS, ROWS_PARSED, ROWS_LOADED, ERROR_MESSAGE,
             STARTED_AT, COMPLETED_AT)
        VALUES
            (:V_ATTEMPT_ID, :P_BATCH_ID, 'CUSTOMERS', :V_FILE_NAME,
             '@ECOMMERCE_ANALYTICS_DB.BRONZE.CUSTOMER_STAGE',
             'SKIPPED', 0, 0,
             'Previously loaded successfully; duplicate load prevented.',
             CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET CUSTOMER_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'CUSTOMERS',
            'file_name', V_FILE_NAME,
            'status', 'ALREADY_LOADED',
            'rows_loaded', 0,
            'message', 'A successful load already exists; duplicate load prevented.'
        );
    END IF;

    -- 4. Record the attempt before COPY.
    -- LIST is a standalone stage command and is not supported inside
    -- this SQL procedure. COPY checks the exact FILES entry directly.
    -- If the file is absent or COPY fails, the exception handler records
    -- the error against this attempt in FILE_LOAD_LOG.
    INSERT INTO ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
        (LOAD_ATTEMPT_ID, BATCH_ID, SOURCE_NAME, FILE_NAME, STAGE_NAME,
         LOAD_STATUS, STARTED_AT)
    VALUES
        (:V_ATTEMPT_ID, :P_BATCH_ID, 'CUSTOMERS', :V_FILE_NAME,
         '@ECOMMERCE_ANALYTICS_DB.BRONZE.CUSTOMER_STAGE',
         'STARTED', CURRENT_TIMESTAMP());

    UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
       SET CUSTOMER_STATUS = 'RUNNING',
           UPDATED_AT = CURRENT_TIMESTAMP()
     WHERE BATCH_ID = :P_BATCH_ID;

    -- 5. COPY source fields plus Snowflake file metadata into the RAW table.
    V_COPY_SQL :=
        'COPY INTO ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_CUSTOMERS (' ||
        'CUSTOMER_ID,
        CUSTOMER_NAME,
        GENDER,
        DATE_OF_BIRTH,
        EMAIL,
        CITY,
        STATE,
        POSTAL_CODE,
        REGISTRATION_DATE,
        PREFERRED_PAYMENT_METHOD,
        LAST_UPDATED_AT,
        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID' ||
        ') FROM (SELECT ' ||
        'T.$1::VARCHAR,
            T.$2::VARCHAR,
            T.$3::VARCHAR,
            T.$4::VARCHAR,
            T.$5::VARCHAR,
            T.$6::VARCHAR,
            T.$7::VARCHAR,
            T.$8::VARCHAR,
            T.$9::VARCHAR,
            T.$10::VARCHAR,
            T.$11::VARCHAR, ' ||
        '''' || P_BATCH_ID || '''::VARCHAR, ' ||
        'METADATA$FILENAME::VARCHAR, ' ||
        'METADATA$START_SCAN_TIME::TIMESTAMP_NTZ, ' ||
        'METADATA$FILE_ROW_NUMBER::NUMBER(38,0), ' ||
        '''' || V_RUN_ID || '''::VARCHAR ' ||
        'FROM @ECOMMERCE_ANALYTICS_DB.BRONZE.CUSTOMER_STAGE T) ' ||
        'FILES = (''' || V_FILE_NAME || ''') ' ||
        'FILE_FORMAT = (FORMAT_NAME = ' ||
        '''ECOMMERCE_ANALYTICS_DB.BRONZE.ECOMMERCE_CSV_LOAD_FORMAT'') ' ||
        'ON_ERROR = ''ABORT_STATEMENT''';

    EXECUTE IMMEDIATE :V_COPY_SQL;
    V_COPY_QUERY_ID := SQLID;

    -- 6. Read the COPY command result.
    SELECT "status", "rows_parsed", "rows_loaded"
      INTO :V_COPY_STATUS, :V_ROWS_PARSED, :V_ROWS_LOADED
      FROM TABLE(RESULT_SCAN(:V_COPY_QUERY_ID));

    IF (V_COPY_STATUS = 'LOADED') THEN
        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'SUCCESS',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET CUSTOMER_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'CUSTOMERS',
            'file_name', V_FILE_NAME,
            'status', 'SUCCESS',
            'rows_parsed', V_ROWS_PARSED,
            'rows_loaded', V_ROWS_LOADED,
            'copy_query_id', V_COPY_QUERY_ID,
            'ingestion_run_id', V_RUN_ID
        );

    ELSEIF (V_COPY_STATUS = 'LOAD_SKIPPED') THEN
        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'SKIPPED',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               ERROR_MESSAGE = 'Snowflake COPY history indicates this file was already loaded.',
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET CUSTOMER_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'CUSTOMERS',
            'file_name', V_FILE_NAME,
            'status', 'ALREADY_LOADED_BY_COPY_HISTORY',
            'rows_parsed', V_ROWS_PARSED,
            'rows_loaded', V_ROWS_LOADED,
            'copy_query_id', V_COPY_QUERY_ID
        );

    ELSE
        V_ERROR_MESSAGE := 'Unexpected COPY status: ' || COALESCE(V_COPY_STATUS, 'NULL');

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'FAILED',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               ERROR_MESSAGE = :V_ERROR_MESSAGE,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET CUSTOMER_STATUS = 'FAILED',
               LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'CUSTOMERS',
            'file_name', V_FILE_NAME,
            'status', 'FAILED',
            'message', V_ERROR_MESSAGE,
            'copy_query_id', V_COPY_QUERY_ID
        );
    END IF;

EXCEPTION
    WHEN OTHER THEN
        V_ERROR_MESSAGE := SQLERRM;
        V_ERROR_CODE := SQLCODE::VARCHAR;
        V_ERROR_STATE := SQLSTATE;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'FAILED',
               ERROR_CODE = :V_ERROR_CODE,
               ERROR_STATE = :V_ERROR_STATE,
               ERROR_MESSAGE = :V_ERROR_MESSAGE,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET CUSTOMER_STATUS = 'FAILED',
               LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'CUSTOMERS',
            'file_name', V_FILE_NAME,
            'status', 'FAILED',
            'error_code', V_ERROR_CODE,
            'error_state', V_ERROR_STATE,
            'error_message', V_ERROR_MESSAGE
        );
END;
$$;


-- ===========================================================================
-- SP_LOAD_PRODUCTS
-- Source : PRODUCTS
-- Stage  : PRODUCT_STAGE
-- Target : RAW_PRODUCTS
-- ===========================================================================
CREATE OR REPLACE PROCEDURE
    ECOMMERCE_ANALYTICS_DB.BRONZE.SP_LOAD_PRODUCTS(P_BATCH_ID VARCHAR)
RETURNS VARIANT
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
DECLARE
    V_BATCH_NUMBER       VARCHAR(3);
    V_FILE_NAME          VARCHAR(500);
    V_RUN_ID             VARCHAR(100);
    V_ATTEMPT_ID         VARCHAR(100);

    V_PRIOR_SUCCESS      NUMBER DEFAULT 0;
    V_COPY_SQL           VARCHAR;
    V_COPY_QUERY_ID      VARCHAR;
    V_COPY_STATUS        VARCHAR;
    V_ROWS_PARSED        NUMBER DEFAULT 0;
    V_ROWS_LOADED        NUMBER DEFAULT 0;

    V_ERROR_MESSAGE      VARCHAR(5000);
    V_ERROR_CODE         VARCHAR(100);
    V_ERROR_STATE        VARCHAR(100);
BEGIN
    -- 1. Validate batch identifier before deriving a filename.
    IF (P_BATCH_ID IS NULL OR NOT REGEXP_LIKE(P_BATCH_ID, '^BATCH_[0-9][0-9][0-9]$')) THEN
        RETURN OBJECT_CONSTRUCT(
            'source_name', 'PRODUCTS',
            'status', 'FAILED',
            'message', 'Invalid BATCH_ID. Expected format: BATCH_001.'
        );
    END IF;

    V_BATCH_NUMBER := RIGHT(P_BATCH_ID, 3);
    V_FILE_NAME := 'products_' || V_BATCH_NUMBER || '.csv';
    V_RUN_ID := UUID_STRING();
    V_ATTEMPT_ID := UUID_STRING();

    -- 2. Ensure a batch-control row exists.
    MERGE INTO ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL T
    USING (SELECT :P_BATCH_ID AS BATCH_ID) S
       ON T.BATCH_ID = S.BATCH_ID
    WHEN MATCHED THEN UPDATE SET
        T.BATCH_STATUS = 'BRONZE_RUNNING',
        T.INGESTION_RUN_ID = :V_RUN_ID,
        T.STARTED_AT = COALESCE(T.STARTED_AT, CURRENT_TIMESTAMP()),
        T.UPDATED_AT = CURRENT_TIMESTAMP()
    WHEN NOT MATCHED THEN INSERT
        (BATCH_ID, BATCH_STATUS, PRODUCT_STATUS, INGESTION_RUN_ID,
         STARTED_AT, CREATED_AT, UPDATED_AT)
    VALUES
        (:P_BATCH_ID, 'BRONZE_RUNNING', 'PENDING', :V_RUN_ID,
         CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());

    -- 3. Do not load a file that has already completed successfully.
    SELECT COUNT(*)
      INTO :V_PRIOR_SUCCESS
      FROM ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
     WHERE BATCH_ID = :P_BATCH_ID
       AND SOURCE_NAME = 'PRODUCTS'
       AND FILE_NAME = :V_FILE_NAME
       AND LOAD_STATUS = 'SUCCESS';

    IF (V_PRIOR_SUCCESS > 0) THEN
        INSERT INTO ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
            (LOAD_ATTEMPT_ID, BATCH_ID, SOURCE_NAME, FILE_NAME, STAGE_NAME,
             LOAD_STATUS, ROWS_PARSED, ROWS_LOADED, ERROR_MESSAGE,
             STARTED_AT, COMPLETED_AT)
        VALUES
            (:V_ATTEMPT_ID, :P_BATCH_ID, 'PRODUCTS', :V_FILE_NAME,
             '@ECOMMERCE_ANALYTICS_DB.BRONZE.PRODUCT_STAGE',
             'SKIPPED', 0, 0,
             'Previously loaded successfully; duplicate load prevented.',
             CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET PRODUCT_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'PRODUCTS',
            'file_name', V_FILE_NAME,
            'status', 'ALREADY_LOADED',
            'rows_loaded', 0,
            'message', 'A successful load already exists; duplicate load prevented.'
        );
    END IF;

    -- 4. Record the attempt before COPY.
    -- LIST is a standalone stage command and is not supported inside
    -- this SQL procedure. COPY checks the exact FILES entry directly.
    -- If the file is absent or COPY fails, the exception handler records
    -- the error against this attempt in FILE_LOAD_LOG.
    INSERT INTO ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
        (LOAD_ATTEMPT_ID, BATCH_ID, SOURCE_NAME, FILE_NAME, STAGE_NAME,
         LOAD_STATUS, STARTED_AT)
    VALUES
        (:V_ATTEMPT_ID, :P_BATCH_ID, 'PRODUCTS', :V_FILE_NAME,
         '@ECOMMERCE_ANALYTICS_DB.BRONZE.PRODUCT_STAGE',
         'STARTED', CURRENT_TIMESTAMP());

    UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
       SET PRODUCT_STATUS = 'RUNNING',
           UPDATED_AT = CURRENT_TIMESTAMP()
     WHERE BATCH_ID = :P_BATCH_ID;

    -- 5. COPY source fields plus Snowflake file metadata into the RAW table.
    V_COPY_SQL :=
        'COPY INTO ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_PRODUCTS (' ||
        'PRODUCT_ID,
        PRODUCT_NAME,
        BRAND,
        CATEGORY,
        SUB_CATEGORY,
        COST_PRICE,
        SELLING_PRICE,
        LAUNCH_DATE,
        WARRANTY_MONTHS,
        LAST_UPDATED_AT,
        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID' ||
        ') FROM (SELECT ' ||
        'T.$1::VARCHAR,
            T.$2::VARCHAR,
            T.$3::VARCHAR,
            T.$4::VARCHAR,
            T.$5::VARCHAR,
            T.$6::VARCHAR,
            T.$7::VARCHAR,
            T.$8::VARCHAR,
            T.$9::VARCHAR,
            T.$10::VARCHAR, ' ||
        '''' || P_BATCH_ID || '''::VARCHAR, ' ||
        'METADATA$FILENAME::VARCHAR, ' ||
        'METADATA$START_SCAN_TIME::TIMESTAMP_NTZ, ' ||
        'METADATA$FILE_ROW_NUMBER::NUMBER(38,0), ' ||
        '''' || V_RUN_ID || '''::VARCHAR ' ||
        'FROM @ECOMMERCE_ANALYTICS_DB.BRONZE.PRODUCT_STAGE T) ' ||
        'FILES = (''' || V_FILE_NAME || ''') ' ||
        'FILE_FORMAT = (FORMAT_NAME = ' ||
        '''ECOMMERCE_ANALYTICS_DB.BRONZE.ECOMMERCE_CSV_LOAD_FORMAT'') ' ||
        'ON_ERROR = ''ABORT_STATEMENT''';

    EXECUTE IMMEDIATE :V_COPY_SQL;
    V_COPY_QUERY_ID := SQLID;

    -- 6. Read the COPY command result.
    SELECT "status", "rows_parsed", "rows_loaded"
      INTO :V_COPY_STATUS, :V_ROWS_PARSED, :V_ROWS_LOADED
      FROM TABLE(RESULT_SCAN(:V_COPY_QUERY_ID));

    IF (V_COPY_STATUS = 'LOADED') THEN
        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'SUCCESS',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET PRODUCT_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'PRODUCTS',
            'file_name', V_FILE_NAME,
            'status', 'SUCCESS',
            'rows_parsed', V_ROWS_PARSED,
            'rows_loaded', V_ROWS_LOADED,
            'copy_query_id', V_COPY_QUERY_ID,
            'ingestion_run_id', V_RUN_ID
        );

    ELSEIF (V_COPY_STATUS = 'LOAD_SKIPPED') THEN
        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'SKIPPED',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               ERROR_MESSAGE = 'Snowflake COPY history indicates this file was already loaded.',
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET PRODUCT_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'PRODUCTS',
            'file_name', V_FILE_NAME,
            'status', 'ALREADY_LOADED_BY_COPY_HISTORY',
            'rows_parsed', V_ROWS_PARSED,
            'rows_loaded', V_ROWS_LOADED,
            'copy_query_id', V_COPY_QUERY_ID
        );

    ELSE
        V_ERROR_MESSAGE := 'Unexpected COPY status: ' || COALESCE(V_COPY_STATUS, 'NULL');

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'FAILED',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               ERROR_MESSAGE = :V_ERROR_MESSAGE,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET PRODUCT_STATUS = 'FAILED',
               LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'PRODUCTS',
            'file_name', V_FILE_NAME,
            'status', 'FAILED',
            'message', V_ERROR_MESSAGE,
            'copy_query_id', V_COPY_QUERY_ID
        );
    END IF;

EXCEPTION
    WHEN OTHER THEN
        V_ERROR_MESSAGE := SQLERRM;
        V_ERROR_CODE := SQLCODE::VARCHAR;
        V_ERROR_STATE := SQLSTATE;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'FAILED',
               ERROR_CODE = :V_ERROR_CODE,
               ERROR_STATE = :V_ERROR_STATE,
               ERROR_MESSAGE = :V_ERROR_MESSAGE,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET PRODUCT_STATUS = 'FAILED',
               LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'PRODUCTS',
            'file_name', V_FILE_NAME,
            'status', 'FAILED',
            'error_code', V_ERROR_CODE,
            'error_state', V_ERROR_STATE,
            'error_message', V_ERROR_MESSAGE
        );
END;
$$;


-- ===========================================================================
-- SP_LOAD_ORDERS
-- Source : ORDERS
-- Stage  : ORDERS_STAGE
-- Target : RAW_ORDERS
-- ===========================================================================
CREATE OR REPLACE PROCEDURE
    ECOMMERCE_ANALYTICS_DB.BRONZE.SP_LOAD_ORDERS(P_BATCH_ID VARCHAR)
RETURNS VARIANT
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
DECLARE
    V_BATCH_NUMBER       VARCHAR(3);
    V_FILE_NAME          VARCHAR(500);
    V_RUN_ID             VARCHAR(100);
    V_ATTEMPT_ID         VARCHAR(100);

    V_PRIOR_SUCCESS      NUMBER DEFAULT 0;
    V_COPY_SQL           VARCHAR;
    V_COPY_QUERY_ID      VARCHAR;
    V_COPY_STATUS        VARCHAR;
    V_ROWS_PARSED        NUMBER DEFAULT 0;
    V_ROWS_LOADED        NUMBER DEFAULT 0;

    V_ERROR_MESSAGE      VARCHAR(5000);
    V_ERROR_CODE         VARCHAR(100);
    V_ERROR_STATE        VARCHAR(100);
BEGIN
    -- 1. Validate batch identifier before deriving a filename.
    IF (P_BATCH_ID IS NULL OR NOT REGEXP_LIKE(P_BATCH_ID, '^BATCH_[0-9][0-9][0-9]$')) THEN
        RETURN OBJECT_CONSTRUCT(
            'source_name', 'ORDERS',
            'status', 'FAILED',
            'message', 'Invalid BATCH_ID. Expected format: BATCH_001.'
        );
    END IF;

    V_BATCH_NUMBER := RIGHT(P_BATCH_ID, 3);
    V_FILE_NAME := 'orders_' || V_BATCH_NUMBER || '.csv';
    V_RUN_ID := UUID_STRING();
    V_ATTEMPT_ID := UUID_STRING();

    -- 2. Ensure a batch-control row exists.
    MERGE INTO ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL T
    USING (SELECT :P_BATCH_ID AS BATCH_ID) S
       ON T.BATCH_ID = S.BATCH_ID
    WHEN MATCHED THEN UPDATE SET
        T.BATCH_STATUS = 'BRONZE_RUNNING',
        T.INGESTION_RUN_ID = :V_RUN_ID,
        T.STARTED_AT = COALESCE(T.STARTED_AT, CURRENT_TIMESTAMP()),
        T.UPDATED_AT = CURRENT_TIMESTAMP()
    WHEN NOT MATCHED THEN INSERT
        (BATCH_ID, BATCH_STATUS, ORDER_STATUS, INGESTION_RUN_ID,
         STARTED_AT, CREATED_AT, UPDATED_AT)
    VALUES
        (:P_BATCH_ID, 'BRONZE_RUNNING', 'PENDING', :V_RUN_ID,
         CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());

    -- 3. Do not load a file that has already completed successfully.
    SELECT COUNT(*)
      INTO :V_PRIOR_SUCCESS
      FROM ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
     WHERE BATCH_ID = :P_BATCH_ID
       AND SOURCE_NAME = 'ORDERS'
       AND FILE_NAME = :V_FILE_NAME
       AND LOAD_STATUS = 'SUCCESS';

    IF (V_PRIOR_SUCCESS > 0) THEN
        INSERT INTO ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
            (LOAD_ATTEMPT_ID, BATCH_ID, SOURCE_NAME, FILE_NAME, STAGE_NAME,
             LOAD_STATUS, ROWS_PARSED, ROWS_LOADED, ERROR_MESSAGE,
             STARTED_AT, COMPLETED_AT)
        VALUES
            (:V_ATTEMPT_ID, :P_BATCH_ID, 'ORDERS', :V_FILE_NAME,
             '@ECOMMERCE_ANALYTICS_DB.BRONZE.ORDERS_STAGE',
             'SKIPPED', 0, 0,
             'Previously loaded successfully; duplicate load prevented.',
             CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDERS',
            'file_name', V_FILE_NAME,
            'status', 'ALREADY_LOADED',
            'rows_loaded', 0,
            'message', 'A successful load already exists; duplicate load prevented.'
        );
    END IF;

    -- 4. Record the attempt before COPY.
    -- LIST is a standalone stage command and is not supported inside
    -- this SQL procedure. COPY checks the exact FILES entry directly.
    -- If the file is absent or COPY fails, the exception handler records
    -- the error against this attempt in FILE_LOAD_LOG.
    INSERT INTO ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
        (LOAD_ATTEMPT_ID, BATCH_ID, SOURCE_NAME, FILE_NAME, STAGE_NAME,
         LOAD_STATUS, STARTED_AT)
    VALUES
        (:V_ATTEMPT_ID, :P_BATCH_ID, 'ORDERS', :V_FILE_NAME,
         '@ECOMMERCE_ANALYTICS_DB.BRONZE.ORDERS_STAGE',
         'STARTED', CURRENT_TIMESTAMP());

    UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
       SET ORDER_STATUS = 'RUNNING',
           UPDATED_AT = CURRENT_TIMESTAMP()
     WHERE BATCH_ID = :P_BATCH_ID;

    -- 5. COPY source fields plus Snowflake file metadata into the RAW table.
    V_COPY_SQL :=
        'COPY INTO ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDERS (' ||
        'ORDER_ID,
        CUSTOMER_ID,
        ORDER_DATE,
        ORDER_STATUS,
        PAYMENT_STATUS,
        PAYMENT_METHOD,
        SHIPPING_CITY,
        SHIPPING_STATE,
        SHIPPING_POSTAL_CODE,
        SHIPPING_FEE,
        DISCOUNT_AMOUNT,
        ORDER_CHANNEL,
        TAX_AMOUNT,
        TOTAL_ORDER_AMOUNT,
        CURRENCY_CODE,
        ORDER_UPDATED_AT,
        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID' ||
        ') FROM (SELECT ' ||
        'T.$1::VARCHAR,
            T.$2::VARCHAR,
            T.$3::VARCHAR,
            T.$4::VARCHAR,
            T.$5::VARCHAR,
            T.$6::VARCHAR,
            T.$7::VARCHAR,
            T.$8::VARCHAR,
            T.$9::VARCHAR,
            T.$10::VARCHAR,
            T.$11::VARCHAR,
            T.$12::VARCHAR,
            T.$13::VARCHAR,
            T.$14::VARCHAR,
            T.$15::VARCHAR,
            T.$16::VARCHAR, ' ||
        '''' || P_BATCH_ID || '''::VARCHAR, ' ||
        'METADATA$FILENAME::VARCHAR, ' ||
        'METADATA$START_SCAN_TIME::TIMESTAMP_NTZ, ' ||
        'METADATA$FILE_ROW_NUMBER::NUMBER(38,0), ' ||
        '''' || V_RUN_ID || '''::VARCHAR ' ||
        'FROM @ECOMMERCE_ANALYTICS_DB.BRONZE.ORDERS_STAGE T) ' ||
        'FILES = (''' || V_FILE_NAME || ''') ' ||
        'FILE_FORMAT = (FORMAT_NAME = ' ||
        '''ECOMMERCE_ANALYTICS_DB.BRONZE.ECOMMERCE_CSV_LOAD_FORMAT'') ' ||
        'ON_ERROR = ''ABORT_STATEMENT''';

    EXECUTE IMMEDIATE :V_COPY_SQL;
    V_COPY_QUERY_ID := SQLID;

    -- 6. Read the COPY command result.
    SELECT "status", "rows_parsed", "rows_loaded"
      INTO :V_COPY_STATUS, :V_ROWS_PARSED, :V_ROWS_LOADED
      FROM TABLE(RESULT_SCAN(:V_COPY_QUERY_ID));

    IF (V_COPY_STATUS = 'LOADED') THEN
        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'SUCCESS',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDERS',
            'file_name', V_FILE_NAME,
            'status', 'SUCCESS',
            'rows_parsed', V_ROWS_PARSED,
            'rows_loaded', V_ROWS_LOADED,
            'copy_query_id', V_COPY_QUERY_ID,
            'ingestion_run_id', V_RUN_ID
        );

    ELSEIF (V_COPY_STATUS = 'LOAD_SKIPPED') THEN
        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'SKIPPED',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               ERROR_MESSAGE = 'Snowflake COPY history indicates this file was already loaded.',
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDERS',
            'file_name', V_FILE_NAME,
            'status', 'ALREADY_LOADED_BY_COPY_HISTORY',
            'rows_parsed', V_ROWS_PARSED,
            'rows_loaded', V_ROWS_LOADED,
            'copy_query_id', V_COPY_QUERY_ID
        );

    ELSE
        V_ERROR_MESSAGE := 'Unexpected COPY status: ' || COALESCE(V_COPY_STATUS, 'NULL');

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'FAILED',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               ERROR_MESSAGE = :V_ERROR_MESSAGE,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_STATUS = 'FAILED',
               LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDERS',
            'file_name', V_FILE_NAME,
            'status', 'FAILED',
            'message', V_ERROR_MESSAGE,
            'copy_query_id', V_COPY_QUERY_ID
        );
    END IF;

EXCEPTION
    WHEN OTHER THEN
        V_ERROR_MESSAGE := SQLERRM;
        V_ERROR_CODE := SQLCODE::VARCHAR;
        V_ERROR_STATE := SQLSTATE;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'FAILED',
               ERROR_CODE = :V_ERROR_CODE,
               ERROR_STATE = :V_ERROR_STATE,
               ERROR_MESSAGE = :V_ERROR_MESSAGE,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_STATUS = 'FAILED',
               LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDERS',
            'file_name', V_FILE_NAME,
            'status', 'FAILED',
            'error_code', V_ERROR_CODE,
            'error_state', V_ERROR_STATE,
            'error_message', V_ERROR_MESSAGE
        );
END;
$$;


-- ===========================================================================
-- SP_LOAD_ORDER_ITEMS
-- Source : ORDER_ITEMS
-- Stage  : ORDER_ITEMS_STAGE
-- Target : RAW_ORDER_ITEMS
-- ===========================================================================
CREATE OR REPLACE PROCEDURE
    ECOMMERCE_ANALYTICS_DB.BRONZE.SP_LOAD_ORDER_ITEMS(P_BATCH_ID VARCHAR)
RETURNS VARIANT
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
DECLARE
    V_BATCH_NUMBER       VARCHAR(3);
    V_FILE_NAME          VARCHAR(500);
    V_RUN_ID             VARCHAR(100);
    V_ATTEMPT_ID         VARCHAR(100);

    V_PRIOR_SUCCESS      NUMBER DEFAULT 0;
    V_COPY_SQL           VARCHAR;
    V_COPY_QUERY_ID      VARCHAR;
    V_COPY_STATUS        VARCHAR;
    V_ROWS_PARSED        NUMBER DEFAULT 0;
    V_ROWS_LOADED        NUMBER DEFAULT 0;

    V_ERROR_MESSAGE      VARCHAR(5000);
    V_ERROR_CODE         VARCHAR(100);
    V_ERROR_STATE        VARCHAR(100);
BEGIN
    -- 1. Validate batch identifier before deriving a filename.
    IF (P_BATCH_ID IS NULL OR NOT REGEXP_LIKE(P_BATCH_ID, '^BATCH_[0-9][0-9][0-9]$')) THEN
        RETURN OBJECT_CONSTRUCT(
            'source_name', 'ORDER_ITEMS',
            'status', 'FAILED',
            'message', 'Invalid BATCH_ID. Expected format: BATCH_001.'
        );
    END IF;

    V_BATCH_NUMBER := RIGHT(P_BATCH_ID, 3);
    V_FILE_NAME := 'order_items_' || V_BATCH_NUMBER || '.csv';
    V_RUN_ID := UUID_STRING();
    V_ATTEMPT_ID := UUID_STRING();

    -- 2. Ensure a batch-control row exists.
    MERGE INTO ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL T
    USING (SELECT :P_BATCH_ID AS BATCH_ID) S
       ON T.BATCH_ID = S.BATCH_ID
    WHEN MATCHED THEN UPDATE SET
        T.BATCH_STATUS = 'BRONZE_RUNNING',
        T.INGESTION_RUN_ID = :V_RUN_ID,
        T.STARTED_AT = COALESCE(T.STARTED_AT, CURRENT_TIMESTAMP()),
        T.UPDATED_AT = CURRENT_TIMESTAMP()
    WHEN NOT MATCHED THEN INSERT
        (BATCH_ID, BATCH_STATUS, ORDER_ITEM_STATUS, INGESTION_RUN_ID,
         STARTED_AT, CREATED_AT, UPDATED_AT)
    VALUES
        (:P_BATCH_ID, 'BRONZE_RUNNING', 'PENDING', :V_RUN_ID,
         CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());

    -- 3. Do not load a file that has already completed successfully.
    SELECT COUNT(*)
      INTO :V_PRIOR_SUCCESS
      FROM ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
     WHERE BATCH_ID = :P_BATCH_ID
       AND SOURCE_NAME = 'ORDER_ITEMS'
       AND FILE_NAME = :V_FILE_NAME
       AND LOAD_STATUS = 'SUCCESS';

    IF (V_PRIOR_SUCCESS > 0) THEN
        INSERT INTO ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
            (LOAD_ATTEMPT_ID, BATCH_ID, SOURCE_NAME, FILE_NAME, STAGE_NAME,
             LOAD_STATUS, ROWS_PARSED, ROWS_LOADED, ERROR_MESSAGE,
             STARTED_AT, COMPLETED_AT)
        VALUES
            (:V_ATTEMPT_ID, :P_BATCH_ID, 'ORDER_ITEMS', :V_FILE_NAME,
             '@ECOMMERCE_ANALYTICS_DB.BRONZE.ORDER_ITEMS_STAGE',
             'SKIPPED', 0, 0,
             'Previously loaded successfully; duplicate load prevented.',
             CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_ITEM_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDER_ITEMS',
            'file_name', V_FILE_NAME,
            'status', 'ALREADY_LOADED',
            'rows_loaded', 0,
            'message', 'A successful load already exists; duplicate load prevented.'
        );
    END IF;

    -- 4. Record the attempt before COPY.
    -- LIST is a standalone stage command and is not supported inside
    -- this SQL procedure. COPY checks the exact FILES entry directly.
    -- If the file is absent or COPY fails, the exception handler records
    -- the error against this attempt in FILE_LOAD_LOG.
    INSERT INTO ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
        (LOAD_ATTEMPT_ID, BATCH_ID, SOURCE_NAME, FILE_NAME, STAGE_NAME,
         LOAD_STATUS, STARTED_AT)
    VALUES
        (:V_ATTEMPT_ID, :P_BATCH_ID, 'ORDER_ITEMS', :V_FILE_NAME,
         '@ECOMMERCE_ANALYTICS_DB.BRONZE.ORDER_ITEMS_STAGE',
         'STARTED', CURRENT_TIMESTAMP());

    UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
       SET ORDER_ITEM_STATUS = 'RUNNING',
           UPDATED_AT = CURRENT_TIMESTAMP()
     WHERE BATCH_ID = :P_BATCH_ID;

    -- 5. COPY source fields plus Snowflake file metadata into the RAW table.
    V_COPY_SQL :=
        'COPY INTO ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDER_ITEMS (' ||
        'ORDER_ITEM_ID,
        ORDER_ID,
        PRODUCT_ID,
        QUANTITY,
        UNIT_PRICE,
        ITEM_DISCOUNT,
        ITEM_TAX,
        BATCH_ID,
        SOURCE_FILE_NAME,
        LOADED_AT,
        SOURCE_ROW_NUMBER,
        INGESTION_RUN_ID' ||
        ') FROM (SELECT ' ||
        'T.$1::VARCHAR,
            T.$2::VARCHAR,
            T.$3::VARCHAR,
            T.$4::VARCHAR,
            T.$5::VARCHAR,
            T.$6::VARCHAR,
            T.$7::VARCHAR, ' ||
        '''' || P_BATCH_ID || '''::VARCHAR, ' ||
        'METADATA$FILENAME::VARCHAR, ' ||
        'METADATA$START_SCAN_TIME::TIMESTAMP_NTZ, ' ||
        'METADATA$FILE_ROW_NUMBER::NUMBER(38,0), ' ||
        '''' || V_RUN_ID || '''::VARCHAR ' ||
        'FROM @ECOMMERCE_ANALYTICS_DB.BRONZE.ORDER_ITEMS_STAGE T) ' ||
        'FILES = (''' || V_FILE_NAME || ''') ' ||
        'FILE_FORMAT = (FORMAT_NAME = ' ||
        '''ECOMMERCE_ANALYTICS_DB.BRONZE.ECOMMERCE_CSV_LOAD_FORMAT'') ' ||
        'ON_ERROR = ''ABORT_STATEMENT''';

    EXECUTE IMMEDIATE :V_COPY_SQL;
    V_COPY_QUERY_ID := SQLID;

    -- 6. Read the COPY command result.
    SELECT "status", "rows_parsed", "rows_loaded"
      INTO :V_COPY_STATUS, :V_ROWS_PARSED, :V_ROWS_LOADED
      FROM TABLE(RESULT_SCAN(:V_COPY_QUERY_ID));

    IF (V_COPY_STATUS = 'LOADED') THEN
        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'SUCCESS',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_ITEM_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDER_ITEMS',
            'file_name', V_FILE_NAME,
            'status', 'SUCCESS',
            'rows_parsed', V_ROWS_PARSED,
            'rows_loaded', V_ROWS_LOADED,
            'copy_query_id', V_COPY_QUERY_ID,
            'ingestion_run_id', V_RUN_ID
        );

    ELSEIF (V_COPY_STATUS = 'LOAD_SKIPPED') THEN
        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'SKIPPED',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               ERROR_MESSAGE = 'Snowflake COPY history indicates this file was already loaded.',
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_ITEM_STATUS = 'SUCCESS',
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDER_ITEMS',
            'file_name', V_FILE_NAME,
            'status', 'ALREADY_LOADED_BY_COPY_HISTORY',
            'rows_parsed', V_ROWS_PARSED,
            'rows_loaded', V_ROWS_LOADED,
            'copy_query_id', V_COPY_QUERY_ID
        );

    ELSE
        V_ERROR_MESSAGE := 'Unexpected COPY status: ' || COALESCE(V_COPY_STATUS, 'NULL');

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'FAILED',
               ROWS_PARSED = :V_ROWS_PARSED,
               ROWS_LOADED = :V_ROWS_LOADED,
               QUERY_ID = :V_COPY_QUERY_ID,
               ERROR_MESSAGE = :V_ERROR_MESSAGE,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_ITEM_STATUS = 'FAILED',
               LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDER_ITEMS',
            'file_name', V_FILE_NAME,
            'status', 'FAILED',
            'message', V_ERROR_MESSAGE,
            'copy_query_id', V_COPY_QUERY_ID
        );
    END IF;

EXCEPTION
    WHEN OTHER THEN
        V_ERROR_MESSAGE := SQLERRM;
        V_ERROR_CODE := SQLCODE::VARCHAR;
        V_ERROR_STATE := SQLSTATE;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.FILE_LOAD_LOG
           SET LOAD_STATUS = 'FAILED',
               ERROR_CODE = :V_ERROR_CODE,
               ERROR_STATE = :V_ERROR_STATE,
               ERROR_MESSAGE = :V_ERROR_MESSAGE,
               COMPLETED_AT = CURRENT_TIMESTAMP()
         WHERE LOAD_ATTEMPT_ID = :V_ATTEMPT_ID;

        UPDATE ECOMMERCE_ANALYTICS_DB.BRONZE.BATCH_CONTROL
           SET ORDER_ITEM_STATUS = 'FAILED',
               LAST_ERROR_MESSAGE = :V_ERROR_MESSAGE,
               UPDATED_AT = CURRENT_TIMESTAMP()
         WHERE BATCH_ID = :P_BATCH_ID;

        RETURN OBJECT_CONSTRUCT(
            'batch_id', P_BATCH_ID,
            'source_name', 'ORDER_ITEMS',
            'file_name', V_FILE_NAME,
            'status', 'FAILED',
            'error_code', V_ERROR_CODE,
            'error_state', V_ERROR_STATE,
            'error_message', V_ERROR_MESSAGE
        );
END;
$$;


-- ---------------------------------------------------------------------------
-- Verify the four procedures and the dedicated COPY file format.
-- ---------------------------------------------------------------------------
SHOW PROCEDURES LIKE 'SP_LOAD_%'
    IN SCHEMA ECOMMERCE_ANALYTICS_DB.BRONZE;

SHOW FILE FORMATS LIKE 'ECOMMERCE_CSV_LOAD_FORMAT'
    IN SCHEMA ECOMMERCE_ANALYTICS_DB.BRONZE;

-- Do not call these procedures until the intended batch files are uploaded.
