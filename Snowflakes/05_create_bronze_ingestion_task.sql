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

-- USE DATABASE ECOMMERCE_ANALYTICS_DB;
-- USE SCHEMA BRONZE;

-- 1. Create the task.
--    CREATE OR REPLACE makes this script rerunnable.
-- CREATE OR REPLACE TASK TASK_BRONZE_INGESTION
--     WAREHOUSE = E_COMMERCE_ANALYTICS_WH
--     COMMENT = 'Runs the Bronze ingestion master procedure for a specified batch'
-- AS
--     CALL ECOMMERCE_ANALYTICS_DB.BRONZE.SP_BRONZE_INGESTION('BATCH_001');
--------------------------
CREATE OR REPLACE TASK
    ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION
    WAREHOUSE = E_COMMERCE_ANALYTICS_WH
    COMMENT = 'Runs Bronze ingestion for the batch specified in task graph configuration'
AS
DECLARE
    V_BATCH_ID VARCHAR;
BEGIN
    V_BATCH_ID :=
        SYSTEM$GET_TASK_GRAPH_CONFIG('batch_id')::VARCHAR;

    CALL ECOMMERCE_ANALYTICS_DB.BRONZE.SP_BRONZE_INGESTION(
        :V_BATCH_ID
    );
END;


-- 2. Confirm that the task exists.
-- SHOW TASKS LIKE 'TASK_BRONZE_INGESTION'
--     IN SCHEMA ECOMMERCE_ANALYTICS_DB.BRONZE;


-- 3. Inspect the task definition and properties.
-- DESCRIBE TASK ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION;


-- ============================================================
-- MANUAL EXECUTION (RUN ONLY AFTER THE PROCEDURES ARE READY)
-- ============================================================
-- EXECUTE TASK starts the task. AWAIT makes Snowflake wait for
-- the task run to finish before returning control.
--
-- Uncomment and run this statement only when ready:
--
-- EXECUTE TASK
--     ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION
-- USING CONFIG = $${"batch_id":"BATCH_001"}$$
-- AWAIT;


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
-- ALTER TASK ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION
--     MODIFY AS
--     CALL ECOMMERCE_ANALYTICS_DB.BRONZE.SP_BRONZE_INGESTION('BATCH_002');
-- --
-- EXECUTE TASK ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION AWAIT;
--
-- No RESUME is needed for these one-time manual executions.
-- If a recurring schedule is added in the future, configure
-- SCHEDULE and then ALTER TASK ... RESUME.
-- ============================================================

--creat the dbt object
CREATE OR REPLACE DBT PROJECT
    ECOMMERCE_ANALYTICS_DB.DBT_DEV.ECOMMERCE_ANALYTICS_DBT
FROM
    'snow://workspace/USER$.PUBLIC."E-commerce-Analytics"/versions/live/Ecommerce_analytics_dbt'
DBT_VERSION = '2.0.0';

--check if the object is created
DESCRIBE DBT PROJECT
    ECOMMERCE_ANALYTICS_DB.DBT_DEV.ECOMMERCE_ANALYTICS_DBT;

--before creating the task make sure teh project is running
EXECUTE DBT PROJECT
    ECOMMERCE_ANALYTICS_DB.DBT_DEV.ECOMMERCE_ANALYTICS_DBT

    ARGS = 'build --target dev'

    ENV_VARS = (
        'DBT_BATCH_ID' = 'BATCH_002'
    );

--createing the task to run the dbt project 
CREATE OR REPLACE TASK
    ECOMMERCE_ANALYTICS_DB.BRONZE.DBT_BUILD_TASK
    WAREHOUSE = E_COMMERCE_ANALYTICS_WH
    AFTER ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION
AS
EXECUTE DBT PROJECT
    ECOMMERCE_ANALYTICS_DB.DBT_DEV.ECOMMERCE_ANALYTICS_DBT
    ARGS = 'build --target dev'
    ENV_VARS = (
        'DBT_BATCH_ID' =
        '{{ select SYSTEM$GET_TASK_GRAPH_CONFIG(\'batch_id\')::string }}'
    );

--check the taks
SHOW TASKS 
IN SCHEMA ECOMMERCE_ANALYTICS_DB.BRONZE;

--Resume the child Task because when the job is running it resuems only the root TASK
--and if the child task are suspended it will skip so we will resume the child task
ALTER TASK
    ECOMMERCE_ANALYTICS_DB.BRONZE.DBT_BUILD_TASK
resume;

--execute the task
EXECUTE TASK
    ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_BRONZE_INGESTION
USING CONFIG = $${"batch_id":"BATCH_002"}$$
AWAIT;

--check the task executon status
WITH latest_run AS (
    SELECT GRAPH_RUN_GROUP_ID
    FROM TABLE(
        ECOMMERCE_ANALYTICS_DB.INFORMATION_SCHEMA.TASK_HISTORY(
            TASK_NAME => 'TASK_BRONZE_INGESTION',
            RESULT_LIMIT => 1
        )
    )
    ORDER BY SCHEDULED_TIME DESC
    LIMIT 1
)
SELECT
    th.NAME,
    th.STATE,
    th.CONFIG,
    th.SCHEDULED_TIME,
    th.QUERY_START_TIME,
    th.COMPLETED_TIME,
    DATEDIFF('second', th.QUERY_START_TIME, th.COMPLETED_TIME) AS DURATION_SEC,
    th.ERROR_MESSAGE
FROM TABLE(
    ECOMMERCE_ANALYTICS_DB.INFORMATION_SCHEMA.TASK_HISTORY(
        RESULT_LIMIT => 50
    )
) th
JOIN latest_run lr
  ON th.GRAPH_RUN_GROUP_ID = lr.GRAPH_RUN_GROUP_ID
ORDER BY th.SCHEDULED_TIME ASC;

---for dbt logs
-- Step 1: Get the QUERY_ID of DBT_BUILD_TASK from the latest graph run
WITH latest_run AS (
    SELECT GRAPH_RUN_GROUP_ID
    FROM TABLE(
        ECOMMERCE_ANALYTICS_DB.INFORMATION_SCHEMA.TASK_HISTORY(
            TASK_NAME => 'TASK_BRONZE_INGESTION',
            RESULT_LIMIT => 1
        )
    )
    ORDER BY SCHEDULED_TIME DESC
    LIMIT 1
)
SELECT
    th.NAME,
    th.STATE,
    th.QUERY_ID,
    th.COMPLETED_TIME
FROM TABLE(
    ECOMMERCE_ANALYTICS_DB.INFORMATION_SCHEMA.TASK_HISTORY(
        RESULT_LIMIT => 50
    )
) th
JOIN latest_run lr
  ON th.GRAPH_RUN_GROUP_ID = lr.GRAPH_RUN_GROUP_ID
WHERE th.NAME = 'DBT_BUILD_TASK';


-- Step 2: Replace <DBT_TASK_QUERY_ID> with the QUERY_ID from Step 1
SELECT
    "SUCCESS",
    "EXCEPTION",
    "STDOUT"
FROM TABLE(RESULT_SCAN('01c92ee3-000e-4774-0003-6022001a254e'));
