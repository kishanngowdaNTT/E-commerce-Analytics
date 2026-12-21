# E-commerce Analytics Pipeline (Snowflake + dbt)

This package replaces the Bronze orchestration layer with a root task, four parallel source loaders, a master gate, and a dbt child task. It preserves the existing dbt project and the Bronze raw/control table contracts.

## Environment assumptions
- Database: `ECOMMERCE_ANALYTICS_DB`
- Warehouse: `E_COMMERCE_ANALYTICS_WH`
- Schema: `BRONZE`; dbt project schema: `DBT_DEV`
- Existing stages: `CUSTOMER_STAGE`, `PRODUCT_STAGE`, `ORDERS_STAGE`, `ORDER_ITEMS_STAGE`
- Existing dbt project object: `ECOMMERCE_ANALYTICS_DB.DBT_DEV.ECOMMERCE_ANALYTICS_DBT`
- Batch filenames: `customers_###.csv`, `products_###.csv`, `orders_###.csv`, `order_items_###.csv`

## Important
1. Do not drop raw tables, stages, file formats, `BATCH_CONTROL`, `FILE_LOAD_LOG`, schemas, warehouse, database, or dbt project.
2. Suspend the old task graph and remove only the obsolete orchestration tasks/procedures listed in `deployment_order.md`.
3. The loader procedures convert explicit missing-file COPY errors to `SKIPPED`; other COPY/SQL errors become `ERROR`. Snowflake error wording can vary, so validate this classification with a deliberately absent file in a non-production batch before relying on it.
4. `BATCH_CONTROL` is a one-row-per-batch current-state table. Do not launch overlapping runs for the same batch. `FILE_LOAD_LOG` retains attempt history.
5. The dbt task passes `DBT_BATCH_ID`; dbt models and `dbt_project.yml` are intentionally not modified.

## Runtime validation boundary
The SQL was assembled and statically inspected in this package. It has not been executed against your Snowflake account, and dbt has not been run here. Execute in the deployment order and share the exact Snowflake output if any statement fails.
