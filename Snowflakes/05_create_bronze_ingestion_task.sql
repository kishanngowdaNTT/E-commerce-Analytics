-- ============================================================
-- SCRIPT 05: CREATE THE BRONZE INGESTION TASK
-- Project: E-commerce Analytics
-- Database: ECOMMERCE_ANALYTICS_DB
-- Schema:   BRONZE
-- Warehouse: E_COMMERCE_ANALYTICS_WH
--
-- Purpose:
--   Create one manually-triggered Snowflake Task that calls
--   SP_BRONZE_INGESTION for BATCH_001.
--
-- Important:
--   - This task is intentionally created WITHOUT a schedule.
--   - Newly created tasks are suspended by default.
--   - Run it manually with EXECUTE TASK ... AWAIT after
--     confirming Scripts 02, 03 and 04 compiled successfully.
-- ============================================================

USE DATABASE ECOMMERCE_ANALYTICS_DB;
USE SCHEMA BRONZE;

-- 1. Create the task.
--    CREATE OR REPLACE makes this script rerunnable.
CREATE OR REPLACE TASK TASK_BRONZE_INGESTION
    WAREHOUSE = E_COMMERCE_ANALYTICS_WH
    COMMENT = 'Runs the Bronze ingestion master procedure for a specified batch'
AS
    CALL ECOMMERCE_ANALYTICS_DB.BRONZE.SP_BRONZE_INGESTION('BATCH_001');


-- 2. Confirm that the task exists.
SHOW TASKS LIKE 'TASK_BRONZE_INGESTION'
    IN SCHEMA ECOMMERCE_ANALYTICS_DB.BRONZE;


-- 3. Inspect the task definition and properties.
DESCRIBE TASK ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION;


-- ============================================================
-- MANUAL EXECUTION (RUN ONLY AFTER THE PROCEDURES ARE READY)
-- ============================================================
-- EXECUTE TASK starts the task. AWAIT makes Snowflake wait for
-- the task run to finish before returning control.
--
-- Uncomment and run this statement only when ready:
--
EXECUTE TASK ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION
    AWAIT;


-- ============================================================
-- CHECK TASK RUN HISTORY AFTER EXECUTION
-- ============================================================
-- SELECT
--     NAME,
--     STATE,
--     SCHEDULED_TIME,
--     QUERY_START_TIME,
--     COMPLETED_TIME,
--     ERROR_CODE,
--     ERROR_MESSAGE
-- FROM TABLE(
--     ECOMMERCE_ANALYTICS_DB.INFORMATION_SCHEMA.TASK_HISTORY(
--         TASK_NAME => 'TASK_BRONZE_INGESTION',
--         SCHEDULED_TIME_RANGE_START => DATEADD('HOUR', -2, CURRENT_TIMESTAMP())
--     )
-- )
-- ORDER BY SCHEDULED_TIME DESC;


-- ============================================================
-- FOR BATCH_002 LATER
-- ============================================================
-- The same task can be reused. First suspend it (safe even if
-- it is already suspended), then change its CALL statement.
--
-- ALTER TASK ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION SUSPEND;
--
ALTER TASK ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION
    MODIFY AS
    CALL ECOMMERCE_ANALYTICS_DB.BRONZE.SP_BRONZE_INGESTION('BATCH_002');
--
EXECUTE TASK ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION AWAIT;
--
-- No RESUME is needed for these one-time manual executions.
-- If a recurring schedule is added in the future, configure
-- SCHEDULE and then ALTER TASK ... RESUME.
-- ============================================================
