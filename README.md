# E-commerce Analytics Platform

An end-to-end, batch-driven e-commerce analytics platform built with **Snowflake, dbt and SQL**, with curated analytical data prepared for business intelligence and dashboarding.

The project models three core business domains—**Customer Management, Product Management and Order Management**—and turns independently delivered customer, product, order and order-item files into governed analytical datasets. It includes automated ingestion orchestration, incremental transformations, data-quality handling, pending-reference recovery, historical customer tracking, batch-level validation and a dashboard definition.

---

## Table of contents

- [Project overview](#project-overview)
- [Business domains](#business-domains)
- [Technology stack](#technology-stack)
- [Architecture](#architecture)
- [Repository structure](#repository-structure)
- [Source data and batch design](#source-data-and-batch-design)
- [Snowflake ingestion and orchestration](#snowflake-ingestion-and-orchestration)
- [dbt transformation architecture](#dbt-transformation-architecture)
- [Data quality and quarantine](#data-quality-and-quarantine)
- [Pending-reference reprocessing](#pending-reference-reprocessing)
- [Customer history with dbt snapshots](#customer-history-with-dbt-snapshots)
- [Gold analytical model](#gold-analytical-model)
- [Batch validation](#batch-validation)
- [Monitoring](#monitoring)
- [Dashboard and BI consumption](#dashboard-and-bi-consumption)
- [Running a batch](#running-a-batch)
- [Dataset summary](#dataset-summary)
- [Configuration and security](#configuration-and-security)
- [Important implementation notes](#important-implementation-notes)

---

## Project overview

E-commerce businesses generate data across customer registration, product catalogue management and customer transactions. These data areas are related, but they do not necessarily arrive together or at the same time. The platform in this repository provides a repeatable way to ingest those source feeds, process new and changed records, handle data-quality issues and publish business-oriented analytical models.

The implemented pipeline follows this high-level flow:

1. Source CSV files are placed in dedicated Snowflake stages.
2. A Snowflake task graph starts a batch and invokes four source loaders in parallel.
3. The loaders copy the source records into Bronze raw tables and record file-level execution details.
4. A master-control step checks the four loader outcomes. The dbt build is allowed to proceed only when each source is either `SUCCESS` or `SKIPPED`.
5. dbt builds staging and intermediate models, applies validation and deduplication, updates Silver models, handles eligible pending-reference records and builds Gold models.
6. A final validation task checks whether the source rows are accounted for from Source to Bronze and from Bronze to Silver or quarantine.
7. The Gold layer is available for reporting and dashboard consumption.

The design is batch-aware and incremental. Source lineage is retained so records can be traced back to their batch, file, source row and ingestion run.

### What the platform is designed to answer

The curated data can support questions such as:

- How many customers and products are in the catalogue?
- How are orders and sales changing over time?
- Which products and categories generate the most sales?
- Which cities and states contribute the most order value?
- Which payment methods and sales channels are used?
- What are customers' order counts and average order values?
- How many units have been sold for each product?
- Which records were rejected, why were they rejected, and were pending references later recovered?

---

## Business domains

The platform is organized around three business domains. The physical source data is delivered through four files because order headers and order lines have different grains.

### 1. Customer Management

Owns customer profile information, including:

- Customer identifier and name
- Gender and date of birth fields present in the source
- Email
- City, state and postal code
- Registration date
- Preferred payment method
- Last-updated timestamp

Customer records can be created or updated independently of an order. Customer updates are processed incrementally, and selected changes to `CITY` and `STATE` are tracked through a dbt snapshot.

### 2. Product Management

Owns product catalogue information, including:

- Product identifier and name
- Brand, category and subcategory
- Cost price and selling price
- Launch date
- Warranty duration
- Last-updated timestamp

Product records can be added or updated independently of sales transactions. Product validation includes business-rule checks such as price and warranty integrity.

### 3. Order Management

Represents customer transactions and contains two related datasets:

- **Orders:** one row per order header, with customer reference, order date, order/payment status, payment method, shipping details, discounts, taxes, currency and total order amount.
- **Order Items:** one row per product line within an order, with order and product references, quantity, purchase-time unit price, item discount and item tax.

An order must reference a valid customer. An order item must reference a valid order and product. Missing references are handled separately from records whose own business data is invalid.

### Source relationships

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : places
    ORDERS ||--o{ ORDER_ITEMS : contains
    PRODUCTS ||--o{ ORDER_ITEMS : appears_in
```

The source grains are:

| Source | Grain |
|---|---|
| Customers | One customer record per source version/update |
| Products | One product record per source version/update |
| Orders | One order header per record |
| Order Items | One product line within an order |

---

## Technology stack

| Technology | Responsibility |
|---|---|
| Snowflake | Cloud data warehouse, staged files, raw tables, control tables, stored procedures, tasks and analytical schemas |
| Snowflake SQL | File ingestion, orchestration logic, monitoring queries and batch validation |
| dbt | SQL-based transformation, model dependencies, incremental processing, tests and snapshots |
| CSV | Source batch delivery format used by the project datasets |
| Snowflake Dashboard | Dashboard definition stored in the repository as `ECOMMERCE_ANALYTICS_PIPELINE/Ecommerce.dash` |
| Power BI / BI tools | Intended consumers of the curated Gold analytical layer; a Power BI `.pbix` report is not included in this repository snapshot |

### Snowflake environment

The SQL in the repository uses these Snowflake objects:

| Object | Name |
|---|---|
| Database | `ECOMMERCE_ANALYTICS_DB` |
| Warehouse | `E_COMMERCE_ANALYTICS_WH` |
| Raw and orchestration schema | `BRONZE` |
| dbt staging/intermediate schema | `DBT_DEV` |
| Curated transformation schema | `SILVER` |
| Reporting schema | `GOLD` |
| Snapshot schema | `DBT_SNAPSHOTS` |

The dbt project is deployed as:

`ECOMMERCE_ANALYTICS_DB.DBT_DEV.ECOMMERCE_ANALYTICS_DBT`

The dbt project configuration uses the `dev` target and passes the active batch through the `DBT_BATCH_ID` environment variable.

---

## Architecture

### End-to-end architecture

```mermaid
flowchart TB
    subgraph SRC["Source delivery"]
        C["Customers CSV"]
        P["Products CSV"]
        O["Orders CSV"]
        I["Order Items CSV"]
    end

    subgraph ING["Snowflake ingestion and control"]
        ST["Four dedicated stages"]
        ROOT["TASK_PIPELINE_ROOT"]
        LOAD["Four parallel source loader tasks"]
        RAW["BRONZE raw tables"]
        LOG["FILE_LOAD_LOG"]
        BC["BATCH_CONTROL"]
        MASTER["TASK_MASTER_CONTROL / SP_MASTER_CONTROL"]
    end

    subgraph DBT["dbt transformation"]
        STG["Staging models"]
        INT["Intermediate models: ranking, deduplication, validation and rejection"]
        Q["Silver quarantine models"]
        REP["Pending-reference reprocessing models"]
        SIL["Incremental Silver models"]
        SNAP["Customer snapshot"]
        GOLD["Gold dimensions, facts and aggregates"]
    end

    VAL["TASK_BATCH_VALIDATION"]
    BI["BI / dashboard consumption"]

    C --> ST
    P --> ST
    O --> ST
    I --> ST
    ST --> ROOT
    ROOT --> LOAD
    LOAD --> RAW
    LOAD --> LOG
    LOAD --> BC
    RAW --> STG
    BC --> MASTER
    MASTER --> STG
    STG --> INT
    INT --> Q
    INT --> REP
    REP --> SIL
    INT --> SIL
    SIL --> SNAP
    SIL --> GOLD
    GOLD --> BI
    GOLD --> VAL
    Q --> VAL
    RAW --> VAL
    LOG --> VAL
```

The diagram is a conceptual view of the implemented dependencies. The actual Snowflake task graph controls ingestion and dbt execution; dbt controls model dependencies within the transformation project.

### Data layers

| Layer | Schema | Purpose |
|---|---|---|
| Raw ingestion | `BRONZE` | Stores source records with batch and file lineage |
| Staging | `DBT_DEV` | Reads Bronze data and standardizes source fields |
| Intermediate | `DBT_DEV` | Ranks, deduplicates, validates and separates rejected records; prepares eligible records for reprocessing |
| Silver | `SILVER` | Stores accepted, deduplicated business entities and quarantine tables |
| Snapshots | `DBT_SNAPSHOTS` | Preserves tracked historical customer versions |
| Gold | `GOLD` | Provides dimensions, facts and aggregate models for analytics |

---

## Repository structure

```text
.
├── Datasets/
│   ├── BATCH_001/
│   │   ├── customers_001.csv
│   │   ├── products_001.csv
│   │   ├── orders_001.csv
│   │   └── order_items_001.csv
│   ├── BATCH_002/
│   │   ├── customers_002.csv
│   │   ├── products_002.csv
│   │   ├── orders_002.csv
│   │   └── order_items_002.csv
│   ├── DOCUMENTATION/
│   │   ├── batch_summary.csv
│   │   ├── complete_rejection_register.csv
│   │   ├── reprocessing_scenarios.csv
│   │   ├── order_item_reprocessing_detail.csv
│   │   ├── final_silver_targets.csv
│   │   ├── financial_reconciliation_expected.csv
│   │   ├── snapshot_scenarios.csv
│   │   └── ...
│   └── README.md
│
├── ECOMMERCE_ANALYTICS_PIPELINE/
│   ├── 01_INFRASTRUCTURE/
│   ├── 02_STORED_PROCEDURES/
│   ├── 03_TASK_ORCHESTRATION/
│   ├── 04_MONITORING/
│   ├── 05_VALIDATION/
│   ├── 06_CLEAN_UP/
│   ├── 07_DEPLOYMENT_AND_DOCUMENTATION/
│   └── Ecommerce.dash
│
├── Ecommerce_analytics_dbt/
│   ├── models/
│   │   ├── staging/
│   │   ├── intermediate/
│   │   ├── silver/
│   │   └── gold/
│   ├── snapshots/
│   ├── tests/
│   ├── macros/
│   ├── dbt_project.yml
│   ├── dbt_projects_profiles.yml
│   └── packages.yml
│
└── README.md
```

### Main folder responsibilities

- `Datasets/` contains the two source batches and supporting QA/reconciliation documentation.
- `01_INFRASTRUCTURE/` contains Snowflake setup SQL and the setup notebook for the warehouse, database, schemas, file formats and stages, plus Bronze/control table definitions.
- `02_STORED_PROCEDURES/` contains the shared file loader, four source-specific wrappers and the master-control procedure.
- `03_TASK_ORCHESTRATION/` defines the root task, parallel loader tasks, master-control task, dbt task and task-graph setup.
- `04_MONITORING/` contains task-history, batch-ingestion and table-inspection queries.
- `05_VALIDATION/` contains batch validation tables, the validation procedure, the final validation task and report queries.
- `06_CLEAN_UP/` contains cleanup scripts. These should only be used with the intended environment and an understood reset plan.
- `07_DEPLOYMENT_AND_DOCUMENTATION/` contains deployment-order, rollback and pipeline-specific documentation.
- `Ecommerce_analytics_dbt/` is the dbt project, including models, tests, macros and snapshots.

---

## Source data and batch design

The project uses a shared batch ID across the source files that belong to one delivery.

Examples:

- `BATCH_001`
- `BATCH_002`
- `BATCH_003`

The shared ID makes it possible to trace a record across the ingestion and transformation layers.

### File naming convention

The loader procedures construct file names from the source name and the three-digit batch suffix:

| Source | Batch 001 filename | Stage |
|---|---|---|
| Customers | `customers_001.csv` | `CUSTOMER_STAGE` |
| Products | `products_001.csv` | `PRODUCT_STAGE` |
| Orders | `orders_001.csv` | `ORDERS_STAGE` |
| Order Items | `order_items_001.csv` | `ORDER_ITEMS_STAGE` |

The four source stages are in `ECOMMERCE_ANALYTICS_DB.BRONZE`.

### Source lineage

The Bronze loader adds the following metadata to each loaded record:

| Column | Meaning |
|---|---|
| `BATCH_ID` | Logical source delivery |
| `SOURCE_FILE_NAME` | Source file from which the record was loaded |
| `LOADED_AT` | File scan/load timestamp captured by the loader |
| `SOURCE_ROW_NUMBER` | Source file row number from Snowflake file metadata |
| `INGESTION_RUN_ID` | Identifier shared by the task-graph run |

This lineage is retained through staging and intermediate processing and is used to trace accepted and quarantined records.

### Missing files and repeat loads

The shared loader checks whether a file for the same batch/source has already loaded successfully. If so, it records a `SKIPPED` attempt rather than loading it again. A missing file is also classified as `SKIPPED` when the caught Snowflake error text indicates that the file is absent. Other exceptions are recorded as `ERROR`.

The file-level attempt history is retained in `BRONZE.FILE_LOAD_LOG`. Batch-level current state is maintained in `BRONZE.BATCH_CONTROL`.

A `SKIPPED` source is acceptable to the master gate. This supports deliveries where only some source domains have new files.

---

## Snowflake ingestion and orchestration

### Control tables

#### `BRONZE.FILE_LOAD_LOG`

Stores one row per file-load attempt. It records:

- Batch, source, file and stage
- Attempt ID and pipeline run ID
- Load status
- Parsed and loaded row counts
- COPY query ID
- Error code, state and message
- Start and completion timestamps

A retry creates another attempt record; it does not overwrite the earlier attempt.

#### `BRONZE.BATCH_CONTROL`

Stores one current-state row per batch. It tracks:

- Overall batch status
- Customer, Product, Order and Order Item loader statuses
- Shared ingestion run ID
- Start and completion timestamps
- Last error message

### Stored procedures

| Procedure | Responsibility |
|---|---|
| `SP_LOAD_SOURCE` | Shared loading logic used by the source-specific procedures |
| `SP_LOAD_CUSTOMERS` | Loads the batch's customer file |
| `SP_LOAD_PRODUCTS` | Loads the batch's product file |
| `SP_LOAD_ORDERS` | Loads the batch's order file |
| `SP_LOAD_ORDER_ITEMS` | Loads the batch's order-item file |
| `SP_MASTER_CONTROL` | Checks the four source statuses and marks Bronze complete or failed |

The four source wrappers provide fixed source-to-table mappings to the shared loader. The shared procedure validates the batch ID, constructs the expected filename, prevents a previously successful file from being loaded again, runs `COPY INTO` and records the outcome.

### Task graph

The implemented task sequence is:

```mermaid
flowchart TD
    A["TASK_PIPELINE_ROOT<br/>Initialize batch and run ID"]
    B["TASK_LOAD_CUSTOMERS"]
    C["TASK_LOAD_PRODUCTS"]
    D["TASK_LOAD_ORDERS"]
    E["TASK_LOAD_ORDER_ITEMS"]
    F["TASK_MASTER_CONTROL<br/>All four loader branches complete"]
    G["TASK_DBT_BUILD<br/>Execute dbt build"]
    H["TASK_BATCH_VALIDATION<br/>Validate batch accounting"]

    A --> B
    A --> C
    A --> D
    A --> E
    B --> F
    C --> F
    D --> F
    E --> F
    F --> G
    G --> H
```

#### Execution responsibilities

1. `TASK_PIPELINE_ROOT` reads `batch_id` from task graph configuration, validates the `BATCH_###` format, creates a new run ID and initializes the batch-control row.
2. The four source tasks run as parallel branches. Each calls its source loader and writes its result to the matching status column in `BATCH_CONTROL`.
3. `TASK_MASTER_CONTROL` runs after all four loader tasks finish. `SP_MASTER_CONTROL` permits progression only when all four statuses are `SUCCESS` or `SKIPPED`.
4. `TASK_DBT_BUILD` runs after the master-control task and executes the deployed dbt project with `DBT_BATCH_ID` set from the graph configuration.
5. `TASK_BATCH_VALIDATION` runs after the dbt task and records the batch-accounting result.

If a source loader returns `ERROR`, or a source status is incomplete or invalid, the master control marks the batch `BRONZE_FAILED` and raises an exception. The dbt child task is therefore not allowed to proceed through the successful master-control path.

---

## dbt transformation architecture

The dbt project is configured in `Ecommerce_analytics_dbt/dbt_project.yml`.

- Staging models are views in `DBT_DEV`.
- Intermediate models are views in `DBT_DEV`.
- Silver models are incremental models using `MERGE`.
- Gold models are tables.
- Customer snapshots are stored in `DBT_SNAPSHOTS`.

The active batch is read through the dbt variable `batch_id`, populated from `DBT_BATCH_ID` at runtime.

### 1. Staging layer

The staging models read the four Bronze raw tables:

- `stg_customers`
- `stg_products`
- `stg_orders`
- `stg_order_items`

They provide the first dbt transformation layer over the ingested source records and retain the source metadata needed downstream.

### 2. Intermediate layer

The intermediate models apply the processing steps required before records can enter Silver.

For each business area, the project contains ranking, deduplication, validation and rejection models.

| Domain | Ranked | Deduplicated | Validated | Rejected |
|---|---|---|---|---|
| Customers | `int_customers_ranked` | `int_customers_deduplicated` | `int_customers_validated` | `int_customers_rejected` |
| Products | `int_products_ranked` | `int_products_deduplicated` | `int_products_validated` | `int_products_rejected` |
| Orders | `int_orders_ranked` | `int_orders_deduplicated` | `int_orders_validated` | `int_orders_rejected` |
| Order Items | `int_order_items_ranked` | `int_order_items_deduplicated` | `int_order_items_validated` | `int_order_items_rejected` |

The validation and rejection models distinguish between invalid business data, duplicate records and pending references where applicable.

### 3. Silver layer

Silver stores the accepted current business records and separate quarantine tables.

| Accepted model | Quarantine model | Merge key |
|---|---|---|
| `SILVER_CUSTOMERS` | `QUARANTINE_CUSTOMERS` | `CUSTOMER_ID` |
| `SILVER_PRODUCTS` | `QUARANTINE_PRODUCTS` | `PRODUCT_ID` |
| `SILVER_ORDERS` | `QUARANTINE_ORDERS` | `ORDER_ID` |
| `SILVER_ORDER_ITEMS` | `QUARANTINE_ORDER_ITEMS` | `ORDER_ITEM_ID` |

The four accepted Silver models use incremental `MERGE` materialization.

Customer and Product models use `LAST_UPDATED_AT` to avoid applying an incoming version that is not newer than the existing version. Orders use `ORDER_ID` as the merge key and compare `ORDER_UPDATED_AT` when deciding whether an incoming version is eligible. Order Items use `ORDER_ITEM_ID` and insert previously unseen item IDs.

### 4. Gold layer

Gold models are rebuilt as tables and are organized for reporting:

- Customer dimension and customer metrics
- Product dimension and product metrics
- Order and order-item facts
- Order metrics
- Shared date dimension

The Gold layer is described in more detail below.

---

## Data quality and quarantine

The project separates three important outcomes.

| Outcome | Meaning | Quarantine lifecycle |
|---|---|---|
| Valid | The record passes its applicable business and reference checks | Accepted into Silver |
| Invalid | The record's own data fails a business validation rule | Quarantined as `CLOSED` |
| Pending Reference | The record's data is otherwise eligible, but a required related record is not yet available | Quarantined as `OPEN` |
| Duplicate | The record loses the applicable duplicate-resolution rule | Quarantined as `CLOSED` |

The quarantine models preserve the original business columns, rejection details and source lineage. They also add lifecycle fields such as:

- `QUARANTINE_STATUS`
- `QUARANTINED_AT`
- `RECOVERED_IN_BATCH_ID`
- `RESOLVED_AT`

`CLOSED` represents a non-recoverable invalid/duplicate rejection in the current pending-reference workflow. It is not the same as a successfully recovered record. Successful pending-reference recovery changes the status to `RESOLVED`.

---

## Pending-reference reprocessing

A key feature of the project is the ability to recover records that were initially rejected because a related business record had not arrived yet.

For example:

1. An order arrives in `BATCH_001` with a valid-looking order payload but references a customer that is not yet present in Silver.
2. The order is classified as `PENDING_REFERENCE` and written to `QUARANTINE_ORDERS` with status `OPEN`.
3. A later batch loads the missing customer into `SILVER_CUSTOMERS`.
4. `int_orders_ready_for_reprocessing` selects eligible OPEN pending-reference orders and joins them to `SILVER_CUSTOMERS`.
5. The `silver_orders` model combines current-batch orders with eligible recovered orders, deduplicates the combined input and applies its incremental merge.
6. After the Silver model succeeds, its `post_hook` updates the matching quarantine record to `RESOLVED`, writes the recovery batch ID and sets the resolution timestamp.

The reprocessing models are:

- `int_new_customer_keys`
- `int_new_product_keys`
- `int_orders_ready_for_reprocessing`
- `int_order_items_ready_for_reprocessing`

The order reprocessing model requires the customer reference to exist in Silver. The order-item reprocessing model requires both its order and product references to exist in Silver.

### Order-item example

An order item may be pending because its parent order or product is missing. It remains OPEN until both required references are available. Once eligible, it is combined with current-batch order items and passed to `SILVER_ORDER_ITEMS`.

### Why source lineage matters

A recovered record retains its original `BATCH_ID`, source file, source row number and ingestion run ID. The recovery batch is recorded separately in `RECOVERED_IN_BATCH_ID`.

The post-hook matches the exact source lineage between the quarantine row and the row now present in the Silver model. It does not resolve every quarantine row that happens to share the same business ID.

### Recovery lifecycle

```mermaid
flowchart TD
    A["Record fails reference check"]
    B["Quarantine record created<br/>PENDING_REFERENCE / OPEN"]
    C["Later batch loads missing parent/reference"]
    D["Ready-for-reprocessing model<br/>checks OPEN pending records"]
    E{"All required references<br/>now available?"}
    F["Record remains OPEN"]
    G["Eligible record combined<br/>with current-batch records"]
    H["Silver incremental MERGE"]
    I["Post-hook matches exact<br/>source lineage"]
    J["Quarantine status = RESOLVED<br/>Recovery batch and timestamp set"]

    A --> B --> C --> D --> E
    E -- "No" --> F
    E -- "Yes" --> G --> H --> I --> J
    F --> D
```

Invalid and duplicate records are not selected by the pending-reference recovery models.

---

## Customer history with dbt snapshots

The project includes the snapshot:

`snapshots/customer/snap_customers.sql`

It uses:

- Unique key: `CUSTOMER_ID`
- Strategy: `check`
- Tracked columns: `CITY`, `STATE`
- Target schema: `DBT_SNAPSHOTS`

This means a new historical version is created when the tracked city or state changes. Changes to fields outside the configured `check_cols` do not by themselves create a new snapshot version.

The Gold `DIM_CUSTOMER` model uses the snapshot's SCD metadata to expose:

- `CUSTOMER_KEY`
- `EFFECTIVE_FROM`
- `EFFECTIVE_TO`
- `IS_CURRENT`

This supports analysis using the current customer version while retaining historical versions for the tracked attributes.

---

## Gold analytical model

The Gold layer is designed to provide business-friendly dimensions, facts and aggregates rather than requiring reporting tools to reconstruct operational relationships.

### Dimensions

| Model | Purpose |
|---|---|
| `DIM_CUSTOMER` | Customer attributes and snapshot-based effective dates, including current-version indicator |
| `DIM_PRODUCT` | Product catalogue attributes |
| `DIM_DATE` | Shared calendar dimension with day, week, month, quarter, year and calendar flags |

`DIM_DATE` generates a continuous date spine covering the business-date range represented by customer registration, product launch and order dates in Silver.

### Fact tables

| Model | Grain / purpose |
|---|---|
| `FACT_ORDERS` | One row per accepted order, joined to the current customer dimension version and order date dimension |
| `FACT_ORDER_ITEMS` | One row per accepted order item, enriched with the order's customer and date keys |

`FACT_ORDER_ITEMS` calculates:

- `GROSS_ITEM_AMOUNT = QUANTITY × UNIT_PRICE`
- `NET_ITEM_AMOUNT = QUANTITY × UNIT_PRICE - ITEM_DISCOUNT + ITEM_TAX`

### Aggregate models

| Model | Business measures |
|---|---|
| `AGG_CUSTOMER_METRICS` | Order count, total order amount, average order value, first/last order date, order-item count and purchased quantity |
| `AGG_PRODUCT_METRICS` | Orders, order items, units sold, gross sales, discounts, tax, net sales, average selling price and customer count |
| `AGG_ORDER_METRICS` | Order-level attributes together with item counts, quantities, gross item amount, item discounts, item tax and net item amount |

### Simplified analytical relationships

```mermaid
erDiagram
    DIM_CUSTOMER ||--o{ FACT_ORDERS : customer
    DIM_DATE ||--o{ FACT_ORDERS : order_date
    FACT_ORDERS ||--o{ FACT_ORDER_ITEMS : contains
    DIM_PRODUCT ||--o{ FACT_ORDER_ITEMS : product
    DIM_DATE ||--o{ FACT_ORDER_ITEMS : order_date
```

The fact and dimension models are materialized as Gold tables. They are the primary curated data interface for downstream analytics.

---

## Batch validation

The project includes a batch-level validation process that runs after the dbt build.

### Validation tables

Both tables are in `ECOMMERCE_ANALYTICS_DB.BRONZE`:

- `BATCH_VALIDATION_SUMMARY` — one summary row per validation execution.
- `BATCH_VALIDATION_DETAILS` — one row per entity for each validation execution.

Each execution receives a new `VALIDATION_ID`, so manual and automatic validation history is retained.

### Two validation boundaries

**1. Source to Bronze**

For each of the four sources, the procedure compares successful file-load evidence (`ROWS_PARSED` and `ROWS_LOADED`) with the corresponding Bronze raw-table count for the selected batch.

**2. Bronze to Silver / quarantine**

Each Bronze row is accounted for using its exact source lineage. The dispositions are:

- Silver accepted
- Invalid quarantine
- Duplicate quarantine
- Open pending-reference quarantine
- Superseded by a later/current Silver version under a different lineage
- Unaccounted

The accounting equation is:

```text
Bronze records
  = Silver accepted
  + Invalid
  + Duplicate
  + Open pending reference
  + Superseded
  + Unaccounted
```

Resolved pending-reference rows are not counted again as OPEN pending. When a recovered record is represented in Silver under its original lineage, it is counted as Silver accepted.

Open pending-reference records are valid accounted dispositions; their existence alone does not make the batch validation fail. The validation fails when Source-to-Bronze evidence does not reconcile or Bronze records remain unaccounted.

### Automatic and manual validation

The automatic task is:

`BRONZE.TASK_BATCH_VALIDATION`

It runs after `TASK_DBT_BUILD` and calls:

`BRONZE.SP_RUN_BATCH_VALIDATION(batch_id, 'AUTOMATIC')`

A historical batch can also be revalidated manually by calling the procedure with the desired batch ID and `MANUAL` mode. Manual validation is allowed only when the batch is recorded as `BRONZE_COMPLETED`.

Example:

```sql
CALL ECOMMERCE_ANALYTICS_DB.BRONZE.SP_RUN_BATCH_VALIDATION(
    'BATCH_001',
    'MANUAL'
);
```

Use the report queries in:

`ECOMMERCE_ANALYTICS_PIPELINE/05_VALIDATION/04_manual_validation_and_reports.sql`

---

## Monitoring

The repository includes SQL reports for operational checks.

| File | What it shows |
|---|---|
| `04_MONITORING/01_task_execution_report.sql` | Task graph run, task states, timings, query IDs and errors |
| `04_MONITORING/02_batch_ingestion_report.sql` | Batch-level source statuses and file attempts for the current pipeline run |
| `04_MONITORING/03_each_table_data_check.sql` | Inspection queries for Bronze, dbt intermediate models, Silver, quarantine, Gold and snapshots |
| `05_VALIDATION/04_manual_validation_and_reports.sql` | Latest batch validation summary, entity-level detail and validation history |

These scripts are intended for investigation and verification. They do not replace the task graph's orchestration or the validation procedure.

---

## Dashboard and BI consumption

The repository contains:

`ECOMMERCE_ANALYTICS_PIPELINE/Ecommerce.dash`

This is a Snowflake dashboard definition titled **E-commerce Sales Dashboard**. Its Overview tab contains eight tiles:

**Scorecards**
- Total Customers
- Total Products
- Total Orders
- Total Amount

**Charts**
- Sales by City
- Sales by Category
- Sales over Year
- Sales by Payment Method

The dashboard SQL reads from the Gold dimensions and facts, including `DIM_CUSTOMER`, `DIM_PRODUCT`, `FACT_ORDERS` and `FACT_ORDER_ITEMS`.

The Gold layer is also structured for consumption by BI tools such as Power BI. A Power BI `.pbix` report is not included in the repository archive inspected for this README; the dashboard file present here is the Snowflake `.dash` definition.

---

## Running a batch

The SQL scripts are organized for deployment and execution in the numbered folder order. Use the existing Snowflake environment and dbt project configuration.

### 1. Prepare the Snowflake environment

The setup notebook is:

`ECOMMERCE_ANALYTICS_PIPELINE/01_INFRASTRUCTURE/E_setup.ipynb`

It creates or selects the project warehouse and database, creates the main schemas, defines the CSV file formats and creates the four source stages.

The other infrastructure scripts define the Bronze raw tables and ingestion-control tables.

### 2. Deploy stored procedures

Run the SQL files in `02_STORED_PROCEDURES` in this order:

1. `00_shared_loader.sql`
2. `01_load_customers.sql`
3. `02_load_products.sql`
4. `03_load_orders.sql`
5. `04_load_order_items.sql`
6. `05_master_control.sql`

### 3. Deploy the task graph

Create the task definitions in this order:

1. `03_TASK_ORCHESTRATION/01_root_task.sql`
2. `03_TASK_ORCHESTRATION/02_loader_tasks.sql`
3. `03_TASK_ORCHESTRATION/03_master_control_task.sql`
4. `03_TASK_ORCHESTRATION/04_dbt_task_integration.sql`

Create the validation tables and procedure from `05_VALIDATION` before creating/resuming the final validation task. Then use `03_TASK_ORCHESTRATION/05_task_graph_setup.sql` to resume the graph after the definitions and prerequisites are in place.

The task-graph setup script contains a manual execution example. Change the batch ID to the intended batch before running it.

### 4. Place source files in the stages

Upload the batch's files to their corresponding stages, following the exact filename convention. For example, `BATCH_001` uses:

- `customers_001.csv`
- `products_001.csv`
- `orders_001.csv`
- `order_items_001.csv`

### 5. Execute the root task

Only the root task is manually started for a normal orchestrated batch run. Supply the batch ID in the task graph configuration:

```sql
EXECUTE TASK ECOMMERCE_ANALYTICS_DB.BRONZE.TASK_PIPELINE_ROOT
  USING CONFIG=$${"batch_id":"BATCH_001"}$$
  AWAIT;
```

The task graph passes the same batch ID to the loaders and dbt child task. The dbt task supplies it as `DBT_BATCH_ID`.

### 6. Monitor and validate

After execution:

1. Review `01_task_execution_report.sql` for the task graph result.
2. Review `02_batch_ingestion_report.sql` for source statuses and file-level outcomes.
3. Review the Bronze, Silver, quarantine, snapshot and Gold models using `03_each_table_data_check.sql`.
4. Review the automatic batch validation result in `BATCH_VALIDATION_SUMMARY` and `BATCH_VALIDATION_DETAILS`.

Do not run overlapping task-graph executions for the same batch. `BATCH_CONTROL` is a one-row-per-batch current-state table, while `FILE_LOAD_LOG` retains file-attempt history.

---

## Dataset summary

The repository contains two source batches.

| Source | Batch 001 | Batch 002 | Total |
|---|---:|---:|---:|
| Customers | 31 | 19 | 50 |
| Products | 42 | 19 | 61 |
| Orders | 328 | 146 | 474 |
| Order Items | 978 | 429 | 1,407 |
| **Total** | **1,379** | **613** | **1,992** |

The dataset documentation records:

- 59 intentional invalid records
- 30 intentional duplicate-loser records
- 89 intentional invalid/duplicate-loser records in total
- 4.47% of the 1,992 raw rows represented by those invalid and duplicate-loser cases

### Expected accepted Silver population after Batch 002

| Entity | Batch 001 origin | Batch 002 new origin | Final distinct target |
|---|---:|---:|---:|
| Customers | 28 | 12 | 40 |
| Products | 39 | 16 | 55 |
| Orders | 315 | 135 | 450 |
| Order Items | 945 | 405 | 1,350 |

For customers, Batch 002 also includes four updates to existing customer IDs; the final distinct customer target remains 40.

### Reprocessing scenarios represented in the data

The documented Batch 001 pending-reference scenarios include:

- 5 orders waiting for customers
- 15 order-item rows waiting for orders
- 12 order-item rows waiting for products

Batch 002 supplies the missing references, allowing the five orders and 27 order-item rows to be recovered.

The data also includes records intentionally left pending for a future batch:

- 1 order waiting for customer `CUST041`
- 3 order-item rows waiting for the future order

These records demonstrate that pending records can remain OPEN until their required references arrive.

### Customer snapshot scenario

The dataset documentation expects changes to `CITY` and `STATE` for `CUST001`, `CUST002` and `CUST003` to create new snapshot versions. A name/email-only update for `CUST004` is not expected to create a new version because those fields are not in the snapshot's `check_cols`.

The dataset QA documentation and expected results are in `Datasets/DOCUMENTATION/`. These are dataset-level expected outcomes; actual Snowflake/dbt execution results should be checked in the deployed environment.

---

## Configuration and security

- The dbt project configuration is in `Ecommerce_analytics_dbt/dbt_project.yml`.
- The dbt profile configuration file in this repository is named `dbt_projects_profiles.yml`.
- Do not commit Snowflake passwords, private keys, access tokens or other credentials.
- Use an appropriately scoped Snowflake role for deployment and runtime rather than relying on broad administrative privileges in a production environment.
- Protect customer information and restrict access to fields that contain personal data.
- Keep source files and operational logs under the access controls required by the environment.
- The repository `.gitignore` excludes common local dbt outputs and local credential files such as `profiles.yml` and `.env`.

The profile values and credentials required to connect to a real Snowflake account must be configured in the user's environment. Placeholder account/user values in a repository profile are not usable credentials.

---

## Important implementation notes

1. **Batch IDs:** The root task expects the format `BATCH_###`, for example `BATCH_001`.
2. **Source file names:** The shared loader constructs filenames from the source name and the three-digit batch suffix. Keep filenames consistent with that convention.
3. **Partial source deliveries:** A source file can be `SKIPPED` when it is absent or has already loaded successfully. The master gate accepts `SUCCESS` and `SKIPPED`; `ERROR` blocks the dbt task path.
4. **Incremental processing:** Silver models use `MERGE` with entity-specific business keys. Customer and Product updates use `LAST_UPDATED_AT`; Orders use `ORDER_UPDATED_AT`; Order Items use `ORDER_ITEM_ID`.
5. **Reprocessing:** Pending-reference records are selected only while OPEN and only become eligible when the required related Silver records exist. Quarantine status is updated by the post-hook after the corresponding Silver model runs.
6. **Customer history:** The customer snapshot tracks `CITY` and `STATE`, not every customer attribute.
7. **Validation:** Batch validation checks source-to-Bronze loading and Bronze-to-Silver/quarantine accounting. It is not a substitute for every business-specific dbt test or financial reconciliation test.
8. **Dataset QA versus runtime:** The documentation includes programmatically checked dataset expectations. Those expectations should not be presented as proof that a fresh Snowflake deployment has been executed; use Snowflake task history, dbt results and validation tables for runtime evidence.
9. **Cleanup:** Review the cleanup and rollback scripts before use. Do not run cleanup against a shared or production environment without confirming the exact objects and data-reset scope.

---

## Project outcome

This repository brings together batch ingestion, task orchestration, dbt-based transformation, incremental Silver processing, quarantine and recovery, customer history, Gold analytical modelling and batch accounting validation.

The result is a traceable analytics pipeline that can process new source deliveries, preserve source lineage, account for rejected records, recover eligible pending references and publish curated data for e-commerce reporting.
