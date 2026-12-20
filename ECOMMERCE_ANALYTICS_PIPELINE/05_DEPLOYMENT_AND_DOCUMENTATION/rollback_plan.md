# Rollback plan

1. Suspend the new graph starting with `TASK_PIPELINE_ROOT`; suspend all new child tasks as well.
2. Preserve `RAW_*`, `BATCH_CONTROL`, `FILE_LOAD_LOG`, stages, file formats, and dbt project. Do not truncate or drop accumulated data.
3. If rollback is required, recreate the saved prior procedure/task definitions from your pre-deployment export. The old orchestration task names were `TASK_BRONZE_INGESTION` and `DBT_BUILD_TASK`; do not assume their prior definitions can be reconstructed from this package.
4. Drop new tasks only after confirming exact definitions and dependencies: `TASK_DBT_BUILD`, `TASK_MASTER_CONTROL`, `TASK_LOAD_ORDER_ITEMS`, `TASK_LOAD_ORDERS`, `TASK_LOAD_PRODUCTS`, `TASK_LOAD_CUSTOMERS`, `TASK_PIPELINE_ROOT`.
5. Drop new procedures only if no longer needed: `SP_MASTER_CONTROL`, `SP_LOAD_ORDER_ITEMS`, `SP_LOAD_ORDERS`, `SP_LOAD_PRODUCTS`, `SP_LOAD_CUSTOMERS`, `SP_LOAD_SOURCE`.
6. Review task history and `FILE_LOAD_LOG` before retrying. Do not rerun a batch concurrently.
