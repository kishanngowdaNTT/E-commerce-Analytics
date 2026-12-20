--creat the dbt object
CREATE OR REPLACE DBT PROJECT
    ECOMMERCE_ANALYTICS_DB.DBT_DEV.ECOMMERCE_ANALYTICS_DBT
FROM
    'snow://workspace/USER$.PUBLIC."E-commerce-Analytics"/versions/live/Ecommerce_analytics_dbt'
DBT_VERSION = '2.0.0';

-- Update the DBT PROJECT object name/source only if your existing object differs.
-- This project object is not recreated here; preserve the already-uploaded dbt project.
CREATE OR REPLACE TASK ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_DBT_BUILD
  WAREHOUSE=E_COMMERCE_ANALYTICS_WH
  AFTER ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_MASTER_CONTROL
AS
EXECUTE DBT PROJECT ECOMMERCE_ANALYTICS_DB.DBT_DEV.ECOMMERCE_ANALYTICS_DBT
  ARGS='build --target dev'
  ENV_VARS=('DBT_BATCH_ID'='{{ select SYSTEM$GET_TASK_GRAPH_CONFIG(\'batch_id\')::string }}');

--Use this when you want to execute only the dbt task
-- EXECUTE DBT PROJECT ECOMMERCE_ANALYTICS_DB.DBT_DEV.ECOMMERCE_ANALYTICS_DBT
--   ARGS = 'build --target dev'
--   ENV_VARS = ('DBT_BATCH_ID' = 'BATCH_002');