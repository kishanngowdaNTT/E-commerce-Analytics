# Deployment order

## 0. Protect existing data and pause the old graph
- Suspend the existing `TASK_BRONZE_INGESTION` and `DBT_BUILD_TASK`.
- Do not drop any stages, raw tables, control tables, schemas, database, warehouse, or dbt project.
- Export/save the existing task and procedure definitions before replacing them.

## 1. Infrastructure
Run `01_INFRASTRUCTURE/01_file_formats_and_stages.sql`, then `02_bronze_tables.sql`, then `03_ingestion_control_tables.sql`. These are `IF NOT EXISTS` for retained objects. The stage script intentionally does not replace existing stage definitions.

## 2. Stored procedures
Run `02_STORED_PROCEDURES/00_shared_loader.sql`, then the four `01`–`04` source wrappers, then `05_master_control.sql`.

## 3. Task graph
Run `03_TASK_ORCHESTRATION/01_root_task.sql`, `02_loader_tasks.sql`, `03_master_control_task.sql`, and `04_dbt_task_integration.sql`. Run `05_task_graph_setup.sql` last.

## 4. First controlled test
- Upload a complete, small test batch using the exact file naming convention.
- Run only `EXECUTE TASK ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_PIPELINE_ROOT USING CONFIG=$${"batch_id":"BATCH_###"}$$ AWAIT;` with the actual batch id.
- Inspect both reports in `04_MONITORING`. Confirm all four sources have the expected outcome and that dbt runs only after `BRONZE_COMPLETED`.
- Test missing-file SKIPPED classification separately using a disposable batch.

## 5. Old object cleanup (only after new graph passes)
First list objects: `SHOW TASKS IN SCHEMA ECOMMERCE_ANALYTICS_DB.BRONZE;` and `SHOW PROCEDURES IN SCHEMA ECOMMERCE_ANALYTICS_DB.BRONZE;`. Then drop only obsolete orchestration objects, after confirming their exact names: `TASK_BRONZE_INGESTION`, `DBT_BUILD_TASK`, and `SP_BRONZE_INGESTION`. If replacing old single-argument source procedures, drop those exact old signatures only after verifying no other task/caller uses them. Do not drop the four new two-argument wrappers or `SP_LOAD_SOURCE`.

## Notes
- Snowflake task graph child tasks use `AFTER` dependencies. Loader procedures catch operational errors and return a status so each loader task completes normally; the master task checks statuses and raises on `ERROR`, preventing the dbt child task from running. A task-level failure outside a procedure's handler can prevent the master task from being scheduled; inspect the task report in that case.
- Run the deployment scripts in order, one script at a time.
