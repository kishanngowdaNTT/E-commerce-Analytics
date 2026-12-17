# ONLINE SHOPPING ANALYTICS
## End-to-End Data Engineering Project — Technical Architecture & Implementation Design

**Technology Stack:** Snowflake · dbt · Power BI · GitHub  
**Architecture:** Batch-oriented, domain-based data warehouse  
**Business Domains:** Customer Management · Product Management · Order Management  
**Processing Pattern:** Bronze → Staging → Intermediate → Silver → Gold → Power BI

---

# 1. Project Overview

## 1.1 What is Online Shopping Analytics?

Online Shopping Analytics is a data engineering and business intelligence project designed to help an e-commerce company understand its customers, products, orders, and overall sales performance.

An e-commerce business generates data from different business activities:

- Customer registration and profile updates.
- Product creation and catalogue updates.
- Customer orders and payment activities.
- Individual products purchased within each order.
- Shipping, discounts, taxes, and sales transactions.

This information is required by management to answer business questions such as:

- Who are our most valuable customers?
- Which customers make repeat purchases?
- Which products generate the highest revenue?
- Which product categories perform best?
- How much revenue does the business generate every month?
- Which cities and states contribute the most sales?
- What percentage of orders are delivered, pending, or cancelled?
- Which customer segments purchase the most?
- How are sales and customer purchasing patterns changing over time?

Our objective is to build a centralized analytical platform in Snowflake that collects data from different business sources, cleans and integrates it, creates business-oriented analytical models, and exposes the final data to Power BI.

## 1.2 Business Domains

We divide the project into three independent business domains.

### Domain 1: Customer Management

Responsible for maintaining customer information.

Examples:
- Customer registration.
- Customer profile updates.
- Customer membership.
- Customer segmentation.
- Loyalty information.
- Customer location.

### Domain 2: Product Management

Responsible for maintaining the product catalogue.

Examples:
- Product details.
- Brand and category information.
- Product pricing.
- Product launch information.
- Product status.
- Product catalogue updates.

### Domain 3: Order Management

Responsible for customer transactions.

Examples:
- Order creation.
- Order status.
- Payment information.
- Shipping information.
- Products purchased.
- Quantity and purchase price.
- Discounts and taxes.

**Important business relationship:**

Customer and Product domains can operate independently of Orders.

A customer can register without purchasing anything. A product can be added to the catalogue without being sold.

However, an order must reference a valid customer, and each order item must reference a valid order and product.

This dependency will be handled during Silver-layer validation.

---

# 2. Source Data Architecture

## 2.1 Source System Design

We are following a domain-based source design.

The company is assumed to receive data from independently managed business-domain feeds.

The sources are:

1. Customer source.
2. Product source.
3. Order source.
4. Order Item source.

These are represented as four separate CSV datasets.

In a real organization, these feeds could originate from different applications, databases, APIs, or operational platforms. For this project, we simulate those independently managed sources using CSV files.

We are not assuming that all four feeds come from one denormalized CSV.

## 2.2 Why Four Source Files?

We separate the Order and Order Item datasets because they represent different business grains.

One order can contain multiple products.

For example, a customer places an order containing:
- One laptop.
- Two computer mice.
- One keyboard.

The order header represents the complete transaction, while the order items represent the individual purchased products.

### Customer source

One row represents one customer record.

### Product source

One row represents one product record.

### Orders source

One row represents one order header.

### Order Items source

One row represents one product line within an order.

## 2.3 Final Source Dataset Design

### A. CUSTOMERS.CSV

**Grain:** One record per customer per source version/update.

| Column | Description | Requirement |
|---|---|---|
| customer_id | Unique customer identifier | Required |
| first_name | Customer first name | Required |
| last_name | Customer last name | Required |
| gender | Customer gender, if legitimately collected | Optional |
| date_of_birth | Customer date of birth, if required | Optional |
| email | Customer email address | Required if part of the business process |
| phone_number | Customer contact number | Optional/required by business rules |
| city | Customer city | Recommended |
| state | Customer state | Recommended |
| country | Customer country | Recommended |
| postal_code | Customer postal code | Recommended |
| registration_date | Date the customer registered | Required |
| customer_type | Regular, Premium, etc. | Recommended |
| membership_status | Active, Inactive, etc. | Recommended |
| loyalty_points | Available loyalty points | Optional |
| preferred_payment_method | Customer's preferred payment method | Optional |
| last_updated_at | Timestamp of last profile update | Required for incremental processing |

**Additional recommendations:**

- `customer_id` must remain stable across deliveries.
- Email should be normalized, for example by trimming spaces and standardizing case.
- Email should not automatically be treated as a unique identifier because shared addresses and changed email addresses are possible.
- Gender and date of birth should only be collected if there is a legitimate business requirement.
- Customer PII must be protected with suitable access controls and should not be unnecessarily exposed in Power BI.

### B. PRODUCTS.CSV

**Grain:** One record per product per source version/update.

| Column | Description | Requirement |
|---|---|---|
| product_id | Unique product identifier | Required |
| product_name | Product name | Required |
| brand | Product brand | Recommended |
| category | Product category | Required |
| sub_category | Product subcategory | Optional |
| cost_price | Company's product cost | Recommended |
| selling_price | Current catalogue selling price | Required |
| launch_date | Product launch date | Recommended |
| warranty_months | Product warranty duration in months | Optional |
| product_status | Active, Discontinued, etc. | Required |
| last_updated_at | Last product update timestamp | Required for incremental processing |

**Additional recommendation:**

Add `product_sku` if the business uses a separate stock-keeping identifier.

Product ID and SKU can serve different purposes. Product ID is the warehouse integration key, while SKU is often used for inventory and commercial identification.

**Important pricing rule:**

`selling_price` represents the current catalogue price.

It must not overwrite the historical price at which a customer purchased the product.

The actual purchase-time price is stored in ORDER_ITEMS.

### C. ORDERS.CSV

**Grain:** One record per order.

| Column | Description | Requirement |
|---|---|---|
| order_id | Unique order identifier | Required |
| customer_id | Customer who placed the order | Required |
| order_date | Date and time the order was placed | Required |
| order_status | Pending, Confirmed, Shipped, Delivered, Cancelled, etc. | Required |
| payment_status | Pending, Paid, Failed, Refunded, etc. | Required |
| payment_method | Payment method used for this order | Recommended |
| shipping_city | Shipping destination city | Recommended |
| shipping_state | Shipping destination state | Recommended |
| shipping_fee | Shipping charge | Required for financial reconciliation |
| discount_amount | Order-level discount | Required; zero if none |
| tax_amount | Order-level tax, if applicable | Required; zero if none |
| total_order_amount | Final order amount according to the agreed financial definition | Required |
| order_updated_at | Last update timestamp for the order | Required for incremental processing |

**Additional recommended fields:**

| Column | Why it is useful |
|---|---|
| currency_code | Identifies transaction currency, such as INR |
| shipping_country | Supports international and geographic analysis |
| shipping_postal_code | Supports more detailed delivery-region analysis |
| order_channel | Identifies Website, Mobile App, Marketplace, etc. |
| created_at | Helps distinguish order creation from later updates |

### D. ORDER_ITEMS.CSV

**Grain:** One record per individual product line in an order.

| Column | Description | Requirement |
|---|---|---|
| order_item_id | Unique order-line identifier | Required |
| order_id | Parent order identifier | Required |
| product_id | Product purchased | Required |
| quantity | Number of units purchased | Required |
| unit_price | Product price at purchase time | Required |
| item_discount | Discount applied to the line | Required; zero if none |
| item_tax | Tax applied to the line | Required; zero if none |
| line_total | Final line amount according to the agreed calculation | Required |

**Important recommendations:**

- Use `quantity`, not `quantaty`.
- Use a unique `order_item_id`.
- Preserve `unit_price` as the transaction price.
- Do not calculate historical revenue using the latest product catalogue price.

## 2.4 Important Financial Calculation Rules

We must establish financial definitions before implementing analytics.

For example:

**Gross line amount**

`quantity × unit_price`

**Net line amount**

`gross line amount - item_discount + item_tax`

**Order total**

The order total should reconcile with the sum of applicable line amounts plus shipping and any order-level adjustments.

For example:

`Order Total = Sum of Net Line Amounts + Shipping Fee + Order-Level Tax - Order-Level Discount`

This is an illustrative convention. The source system's actual definition must be confirmed before implementation so that tax and discounts are not counted twice.

If order-level discounts are allocated to individual lines, we must document the allocation rule.

If shipping and order-level tax are stored only at order level, they must not be repeated and summed across every order item.

## 2.5 Source Relationships

The four sources have the following relationships:

| Parent | Child | Relationship |
|---|---|---|
| Customer | Orders | One-to-many |
| Orders | Order Items | One-to-many |
| Products | Order Items | One-to-many |

Example:

CUSTOMERS:

| customer_id | first_name |
|---|---|
| C001 | Rahul |
| C002 | Priya |

PRODUCTS:

| product_id | product_name |
|---|---|
| P001 | Laptop |
| P002 | Mouse |

ORDERS:

| order_id | customer_id |
|---|---|
| O001 | C001 |
| O002 | C002 |

ORDER_ITEMS:

| order_item_id | order_id | product_id | quantity |
|---|---|---|---:|
| I001 | O001 | P001 | 1 |
| I002 | O001 | P002 | 2 |
| I003 | O002 | P001 | 1 |

Here:
- Rahul placed O001.
- O001 contains two different products.
- P001 is sold in both O001 and O002.

---

# 3. Batch Delivery Strategy

Our project follows batch-based ingestion.

The source files arrive periodically, and each delivery is treated as one logical batch.

## 3.1 What Is a Batch ID?

A Batch ID uniquely identifies one complete delivery cycle.

Examples:

| Delivery | Batch ID |
|---|---|
| First delivery | BATCH_001 |
| Second delivery | BATCH_002 |
| Third delivery | BATCH_003 |
| Fourth delivery | BATCH_004 |

The same Batch ID is used across all files belonging to that delivery.

We do not create independent batch sequences for Customer, Product and Orders.

For example, if the third delivery contains only Orders and Order Items, both are assigned BATCH_003.

Customer and Product do not receive new records for that delivery.

When the next delivery arrives, all files received in that delivery carry BATCH_004.

## 3.2 Batch Scenarios

### Batch 001 — Initial Load

All four files arrive:

- customers_001.csv
- products_001.csv
- orders_001.csv
- order_items_001.csv

All four ingestion procedures load their respective files.

dbt processes the initial data.

### Batch 002 — All Sources Updated

New files arrive for all four sources.

All four ingestion tasks identify their new files and load them.

dbt processes the new/changed records and updates the analytical models.

### Batch 003 — Only Orders Arrive

New files:

- orders_003.csv
- order_items_003.csv

No new Customer or Product files arrive.

The Customer and Product ingestion tasks check their stages and skip loading.

Orders and Order Items load their new files.

dbt runs the complete project build, with incremental models processing the appropriate changes.

### Batch 004 — All Sources Arrive Again

All four source feeds have new files.

All four loaders process their eligible new files.

The global Batch ID is BATCH_004.

## 3.3 File Identification

We will not manually specify a different file path for every execution.

Each source has a dedicated Snowflake stage or an appropriately organized stage path.

The loading procedures identify eligible new files from the corresponding source location.

Snowflake COPY INTO load history helps avoid loading previously loaded files again.

We will also maintain our own ingestion-control information.

Files should have unique names for each delivery. If a source needs to resend or correct a file, the correction must follow a controlled replay process rather than relying only on file-name-based load history.

---

# 4. Snowflake Environment Setup

## 4.1 Snowflake Database

We will create one main database:

`ONLINE_ANALYTICS_DB`

It contains the following main schemas:

- BRONZE
- SILVER
- GOLD
- INGESTION_CONTROL
- DBT_SCHEMA (or another deployment schema for the Snowflake dbt project object)

The logical organization is:

```text
ONLINE_ANALYTICS_DB
│
├── BRONZE
│
├── SILVER
│   ├── CUSTOMER
│   ├── PRODUCT
│   ├── ORDERS
│   └── CONTROL
│
├── GOLD
│   ├── CUSTOMER
│   ├── PRODUCT
│   ├── ORDERS
│   ├── SHARED
│   └── ENTERPRISE
│
├── INGESTION_CONTROL
│
└── DBT_SCHEMA
```

The actual Snowflake schema names can be implemented as separate schemas. For example, `SILVER_CUSTOMER`, `SILVER_PRODUCT`, and `SILVER_ORDERS` may be used instead of nested folder-like names.

The important point is that the logical domain separation is preserved.

## 4.2 Warehouse

Create a warehouse for ingestion and transformation.

Example:

`ONLINE_ANALYTICS_WH`

This warehouse will execute:

- COPY INTO operations.
- Stored procedures.
- dbt transformations.
- Snowflake Tasks.

For a production environment, compute sizing and workload separation can be optimized later.

## 4.3 File Format

Create a CSV file format.

It should define:

- File type: CSV.
- Field delimiter.
- Header handling.
- Optional field enclosure.
- Null representation.
- Date and timestamp parsing.
- Error handling expectations.

Example configuration:

```sql
CREATE OR REPLACE FILE FORMAT
ONLINE_ANALYTICS_DB.BRONZE.CSV_FORMAT
TYPE = CSV
FIELD_DELIMITER = ','
SKIP_HEADER = 1
FIELD_OPTIONALLY_ENCLOSED_BY = '"'
NULL_IF = ('NULL', 'null', '');
```

The actual date and timestamp formats must match our generated source files.

## 4.4 Snowflake Stages

Create internal or external stages for source delivery.

For our initial project, an internal Snowflake stage is sufficient.

We can use separate stages:

- CUSTOMER_STAGE
- PRODUCT_STAGE
- ORDERS_STAGE
- ORDER_ITEMS_STAGE

Each stage receives files for its corresponding domain.

Example:

```sql
CREATE STAGE CUSTOMER_STAGE;
CREATE STAGE PRODUCT_STAGE;
CREATE STAGE ORDERS_STAGE;
CREATE STAGE ORDER_ITEMS_STAGE;
```

For a more structured implementation, all stages should be fully qualified with their database and schema names and should use the agreed file format.

---

# 5. Bronze Layer Design

## 5.1 Purpose of Bronze

Bronze is our raw landing layer.

Its purpose is to preserve source information and provide traceability.

We do not perform complex business cleaning in Bronze.

We load source records into their corresponding raw tables and capture ingestion metadata.

## 5.2 Bronze Tables

Create four raw tables:

```text
ONLINE_ANALYTICS_DB.BRONZE
│
├── RAW_CUSTOMERS
├── RAW_PRODUCTS
├── RAW_ORDERS
└── RAW_ORDER_ITEMS
```

Each table contains the source columns plus ingestion metadata.

Recommended metadata columns:

| Column | Purpose |
|---|---|
| BATCH_ID | Delivery batch identifier |
| SOURCE_FILE_NAME | Original file name |
| LOADED_AT | Load timestamp |
| SOURCE_ROW_NUMBER | Source row number, if captured |
| INGESTION_RUN_ID | Identifier for the loader execution, if maintained |

The source business columns should preserve their original values as far as practical.

For raw ingestion, we should also capture rejected file/row load errors rather than silently discarding malformed records.

## 5.3 Bronze Loading Procedures

We create four separate stored procedures:

```text
SP_LOAD_CUSTOMERS
SP_LOAD_PRODUCTS
SP_LOAD_ORDERS
SP_LOAD_ORDER_ITEMS
```

Each procedure is responsible for one source.

Conceptual responsibilities:

**SP_LOAD_CUSTOMERS**
- Identify eligible new customer files.
- Execute COPY INTO RAW_CUSTOMERS.
- Attach the current Batch ID.
- Capture file and row counts.
- Record loading status.

**SP_LOAD_PRODUCTS**
- Identify eligible product files.
- Load RAW_PRODUCTS.
- Attach Batch ID and metadata.
- Record loading status.

**SP_LOAD_ORDERS**
- Identify eligible order files.
- Load RAW_ORDERS.
- Attach Batch ID and metadata.
- Record loading status.

**SP_LOAD_ORDER_ITEMS**
- Identify eligible order-item files.
- Load RAW_ORDER_ITEMS.
- Attach Batch ID and metadata.
- Record loading status.

Conceptual procedure call:

```sql
CALL SP_LOAD_ORDERS('BATCH_003');
```

The actual implementation can use dynamic SQL or static COPY INTO statements, depending on the stage design.

## 5.4 Ingestion Control Table

Create an ingestion-control table to track file processing.

Example:

`INGESTION_CONTROL.FILE_LOAD_LOG`

Recommended columns:

- BATCH_ID
- SOURCE_NAME
- FILE_NAME
- LOAD_STATUS
- STARTED_AT
- COMPLETED_AT
- ROWS_LOADED
- ROWS_REJECTED
- ERROR_MESSAGE

Example:

| Batch | Source | File | Status | Rows |
|---|---|---|---|---:|
| BATCH_001 | CUSTOMER | customers_001.csv | SUCCESS | 1000 |
| BATCH_001 | PRODUCT | products_001.csv | SUCCESS | 500 |
| BATCH_001 | ORDERS | orders_001.csv | SUCCESS | 2000 |
| BATCH_001 | ORDER_ITEMS | order_items_001.csv | SUCCESS | 4500 |

This allows us to understand which files were processed and whether a source was skipped or failed.

We should also maintain a batch-level control record that identifies expected files, received files and the overall batch status.

## 5.5 Difference Between No File and Failed File

These situations must be handled differently:

- No file expected for a source: skip successfully.
- File expected but not received: batch should not be treated as fully ready.
- File received and loaded successfully: SUCCESS.
- File received but load failed: FAILED.
- File received and empty: record the empty delivery distinctly.

For example, if Orders and Order Items are required together, an Orders file arriving without its corresponding Order Items file should be treated according to our delivery contract rather than silently ignored.

---

# 6. dbt Project Architecture

## 6.1 Why dbt?

dbt is responsible for transforming Bronze data into trusted Silver and business-oriented Gold models.

We will maintain:

- One GitHub repository.
- One dbt project.
- One deployed Snowflake dbt project object.
- Separate model folders for Customer, Product and Orders.
- A shared layer for cross-domain processing.
- One complete dbt DAG.

One project does not mean all SQL must be in one file or all domains must be transformed as one monolithic model.

## 6.2 Final dbt Folder Structure

```text
online_analytics_dbt/
│
├── models/
│   │
│   ├── staging/
│   │   ├── customer/
│   │   │   └── stg_customers.sql
│   │   │
│   │   ├── product/
│   │   │   └── stg_products.sql
│   │   │
│   │   └── orders/
│   │       ├── stg_orders.sql
│   │       └── stg_order_items.sql
│   │
│   ├── intermediate/
│   │   ├── customer/
│   │   │   ├── int_customers_ranked.sql
│   │   │   ├── int_customers_deduplicated.sql
│   │   │   ├── int_customers_validated.sql
│   │   │   └── int_customers_rejected.sql
│   │   │
│   │   ├── product/
│   │   │   ├── int_products_ranked.sql
│   │   │   ├── int_products_deduplicated.sql
│   │   │   ├── int_products_validated.sql
│   │   │   └── int_products_rejected.sql
│   │   │
│   │   ├── orders/
│   │   │   ├── int_orders_ranked.sql
│   │   │   ├── int_orders_deduplicated.sql
│   │   │   ├── int_orders_validated.sql
│   │   │   ├── int_orders_rejected.sql
│   │   │   ├── int_order_items_ranked.sql
│   │   │   ├── int_order_items_deduplicated.sql
│   │   │   ├── int_order_items_validated.sql
│   │   │   └── int_order_items_rejected.sql
│   │   │
│   │   └── reprocessing/
│   │       ├── int_new_customer_keys.sql
│   │       ├── int_new_product_keys.sql
│   │       ├── int_orders_ready_for_reprocessing.sql
│   │       └── int_order_items_ready_for_reprocessing.sql
│   │
│   ├── silver/
│   │   ├── customer/
│   │   │   └── silver_customers.sql
│   │   │
│   │   ├── product/
│   │   │   └── silver_products.sql
│   │   │
│   │   ├── orders/
│   │   │   ├── silver_orders.sql
│   │   │   └── silver_order_items.sql
│   │   │
│   │   └── control/
│   │       ├── quarantine_customers.sql
│   │       ├── quarantine_products.sql
│   │       ├── quarantine_orders.sql
│   │       ├── quarantine_order_items.sql
│   │       └── reprocessing_status.sql
│   │
│   ├── gold/
│   │   ├── customer/
│   │   │   ├── dim_customer.sql
│   │   │   └── agg_customer_metrics.sql
│   │   │
│   │   ├── product/
│   │   │   ├── dim_product.sql
│   │   │   └── agg_product_metrics.sql
│   │   │
│   │   ├── orders/
│   │   │   ├── fact_orders.sql
│   │   │   ├── fact_order_items.sql
│   │   │   └── agg_order_metrics.sql
│   │   │
│   │   ├── shared/
│   │   │   ├── dim_date.sql
│   │   │   └── dim_geography.sql
│   │   │
│   │   └── enterprise/
│   │       └── vw_enterprise_sales.sql
│   │
│   └── sources.yml
│
├── macros/
│   ├── generate_schema_name.sql
│   └── common_validation.sql
│
├── tests/
│   ├── customer/
│   ├── product/
│   └── orders/
│
├── snapshots/
├── analyses/
├── dbt_project.yml
└── packages.yml
```

This is the logical project structure. Not every model must be a permanent table. We will choose table, view, incremental or ephemeral materialization according to its purpose.

## 6.3 Source Definitions

`models/sources.yml` defines the four Bronze tables as dbt sources.

Conceptually:

- source: bronze
- table: raw_customers
- table: raw_products
- table: raw_orders
- table: raw_order_items

We use `source()` to access Bronze tables and `ref()` to connect dbt models.

This creates a dependency graph that dbt understands.

---

# 7. Staging Layer

Staging is the first dbt transformation layer.

Its job is to read raw Bronze data and prepare it for further transformation.

We create:

- STG_CUSTOMERS
- STG_PRODUCTS
- STG_ORDERS
- STG_ORDER_ITEMS

Typical staging operations:

- Rename columns consistently.
- Cast data types.
- Standardize dates and timestamps.
- Trim unnecessary spaces.
- Normalize case where appropriate.
- Preserve business identifiers.
- Retain Batch ID and source metadata.

Staging should not perform complex business joins or final analytical calculations.

Example:

`STG_CUSTOMERS` reads `RAW_CUSTOMERS`.

`STG_ORDER_ITEMS` reads `RAW_ORDER_ITEMS`.

We preserve source traceability throughout the pipeline.

---

# 8. Intermediate Layer — Validation and Cleaning

Intermediate models perform the main data-quality and business-rule transformations.

We do not assume that every record arriving from Bronze is valid.

Each domain has its own validation rules.

## 8.1 Customer Intermediate Processing

Flow:

STG_CUSTOMERS  
→ INT_CUSTOMERS_RANKED  
→ INT_CUSTOMERS_DEDUPLICATED  
→ INT_CUSTOMERS_VALIDATED  
→ Accepted records / Rejected records

### Ranking

When multiple versions of the same customer arrive, rank them using customer_id and last_updated_at.

The latest valid source version should be selected according to the agreed source-update rules.

### Deduplication

Remove duplicate business records.

We should distinguish exact duplicate deliveries from legitimate customer updates.

A newer customer update should update the accepted customer profile rather than be rejected as an ordinary duplicate.

### Validation

Example rules:

- customer_id must not be null.
- Required customer name fields must be present.
- registration_date must be valid.
- Email must follow the expected format if supplied.
- loyalty_points must follow the business rules.
- membership_status must be an allowed value.

### Rejected records

Records failing validation are directed to customer quarantine.

A customer does not need an order to be valid.

## 8.2 Product Intermediate Processing

Flow:

STG_PRODUCTS  
→ INT_PRODUCTS_RANKED  
→ INT_PRODUCTS_DEDUPLICATED  
→ INT_PRODUCTS_VALIDATED  
→ Accepted records / Rejected records

Validation examples:

- product_id must not be null.
- product_name must be present.
- category must be valid.
- selling_price must be non-negative.
- cost_price must follow business rules.
- warranty_months must be valid if supplied.
- product_status must be allowed.

A product does not need an order to be valid.

Products that have never been sold remain valid product master records.

## 8.3 Orders Intermediate Processing

Flow:

STG_ORDERS  
→ INT_ORDERS_RANKED  
→ INT_ORDERS_DEDUPLICATED  
→ INT_ORDERS_VALIDATED  
→ Accepted orders / Rejected orders

Validation examples:

- order_id must not be null.
- customer_id must not be null.
- order_date must be valid.
- order_status must be allowed.
- payment_status must be allowed.
- financial amounts must follow business rules.
- customer_id must exist in SILVER_CUSTOMERS.

The final check is a cross-domain reference validation.

An order referring to a missing customer cannot be accepted as a fully valid transaction.

It is quarantined with a reason such as:

CUSTOMER_REFERENCE_NOT_FOUND.

## 8.4 Order Items Intermediate Processing

Flow:

STG_ORDER_ITEMS  
→ INT_ORDER_ITEMS_RANKED  
→ INT_ORDER_ITEMS_DEDUPLICATED  
→ INT_ORDER_ITEMS_VALIDATED  
→ Accepted order items / Rejected order items

Validation examples:

- order_item_id must not be null.
- order_id must exist in accepted SILVER_ORDERS.
- product_id must exist in SILVER_PRODUCTS.
- quantity must be positive.
- unit_price must be valid.
- discounts and taxes must follow business rules.
- line_total must reconcile with the agreed calculation.

An order item is valid only when its parent order and referenced product are valid.

---

# 9. Silver Layer — Trusted Business Data

Silver stores cleaned, deduplicated and validated records.

It is not simply one table per module.

It contains separate entity models and persistent quarantine tables.

## 9.1 Final Snowflake Silver Structure

```text
ONLINE_ANALYTICS_DB
│
└── SILVER
    │
    ├── CUSTOMER
    │   ├── SILVER_CUSTOMERS
    │   └── QUARANTINE_CUSTOMERS
    │
    ├── PRODUCT
    │   ├── SILVER_PRODUCTS
    │   └── QUARANTINE_PRODUCTS
    │
    ├── ORDERS
    │   ├── SILVER_ORDERS
    │   ├── SILVER_ORDER_ITEMS
    │   ├── QUARANTINE_ORDERS
    │   └── QUARANTINE_ORDER_ITEMS
    │
    └── CONTROL
        └── REPROCESSING_STATUS
```

## 9.2 Customer Silver

`SILVER_CUSTOMERS` contains accepted customer master records.

It can be incrementally updated when new or changed customer records arrive.

Customer records are independent of Orders.

## 9.3 Product Silver

`SILVER_PRODUCTS` contains accepted product master records.

It is incrementally updated as new products or catalogue changes arrive.

Product records are independent of Orders.

## 9.4 Orders Silver

`SILVER_ORDERS` contains accepted order headers.

One row represents one order.

`SILVER_ORDER_ITEMS` contains accepted order lines.

One row represents one purchased product line.

These are separate because their business grains are different.

---

# 10. Cross-Domain Validation

This is one of the most important parts of our project.

Customer and Product data can exist independently.

Orders and Order Items depend on those entities.

### Example

Customer Silver:

| customer_id |
|---|
| C001 |
| C002 |

Product Silver:

| product_id |
|---|
| P001 |
| P002 |

Orders:

| order_id | customer_id |
|---|---|
| O001 | C001 |
| O002 | C099 |

Order Items:

| order_item_id | order_id | product_id |
|---|---|---|
| I001 | O001 | P001 |
| I002 | O001 | P099 |
| I003 | O002 | P001 |

Validation results:

| Record | Result | Reason |
|---|---|---|
| O001 | Accepted | Customer exists |
| O002 | Quarantined | Customer missing |
| I001 | Accepted | Order and product exist |
| I002 | Quarantined | Product missing |
| I003 | Quarantined | Parent order not accepted |

Important rules:

1. Do not reject valid Customer records because an Order is invalid.
2. Do not reject valid Product records because an Order Item is invalid.
3. A valid Order header can remain accepted even if one of its order items is invalid.
4. An Order Item cannot be accepted when its parent Order is invalid.
5. Cross-domain reference checks must use the accepted Silver entities.

We use dbt `ref()` dependencies to enforce execution ordering.

For example, order validation references `silver_customers`.

Order-item validation references `silver_orders` and `silver_products`.

---

# 11. Quarantine Architecture

Quarantine stores records that failed validation.

We will maintain one persistent quarantine table per source.

We will not create a separate quarantine history table in the initial implementation.

## 11.1 Quarantine Tables

- QUARANTINE_CUSTOMERS
- QUARANTINE_PRODUCTS
- QUARANTINE_ORDERS
- QUARANTINE_ORDER_ITEMS

## 11.2 Quarantine Columns

Recommended common fields:

| Column | Purpose |
|---|---|
| RECORD_KEY | Business identifier |
| BATCH_ID | Original batch |
| SOURCE_FILE_NAME | Source file |
| REJECTION_REASON | Why the record failed |
| STATUS | OPEN or RESOLVED |
| REJECTED_AT | Original rejection timestamp |
| RESOLVED_AT | Resolution timestamp |
| RESOLVED_BATCH_ID | Batch in which it was recovered |
| LAST_REPROCESS_ATTEMPT_AT | Latest recovery attempt |
| RAW_RECORD | Original record, where appropriate |

The original source record should remain traceable.

## 11.3 Quarantine Status

We use two main statuses:

OPEN:
The record is rejected and awaiting correction or missing reference data.

RESOLVED:
The record has passed reprocessing and has been accepted into Silver.

We update the existing quarantine record rather than deleting it.

Example:

| order_id | rejection_reason | status | rejected_batch | resolved_batch |
|---|---|---|---|---|
| O102 | CUSTOMER_NOT_FOUND | RESOLVED | BATCH_003 | BATCH_004 |
| O103 | CUSTOMER_NOT_FOUND | OPEN | BATCH_003 | NULL |

This preserves the current status and basic recovery information.

A status-only design does not provide a complete history of every retry event. If full audit-event tracking becomes necessary, we can add a dedicated history table later.

---

# 12. Incremental Processing Strategy

We will not repeatedly rebuild all historical records in every normal batch.

We will use incremental processing for appropriate Silver and Gold models.

## 12.1 Why Incremental Processing?

Imagine:

| Batch | Orders received |
|---|---:|
| BATCH_001 | 10,000 |
| BATCH_002 | 15,000 |
| BATCH_003 | 20,000 |
| BATCH_004 | 10,000 |

After Batch 003, Bronze contains 45,000 order records.

Batch 004 adds another 10,000.

Our normal Silver processing should handle the new or changed records rather than unnecessarily rebuilding all 55,000 records.

## 12.2 dbt Incremental Models

Appropriate models can use:

- `materialized='incremental'`
- `incremental_strategy='merge'`
- `unique_key`
- Batch ID or reliable change-detection logic.

Conceptual example:

```sql
{{ config(
    materialized='incremental',
    incremental_strategy='merge',
    unique_key='order_id'
) }}

SELECT *
FROM {{ ref('int_orders_validated') }}

{% if is_incremental() %}
WHERE batch_id = '{{ var("batch_id") }}'
{% endif %}
```

This is illustrative, not final production SQL.

Our actual implementation must also account for:
- New records.
- Changed records.
- Multiple updates within a batch.
- Late-arriving records.
- Rejected records that later become valid.
- Duplicate prevention.
- Source corrections and replay.

A simple Batch ID filter is not sufficient for every model.

## 12.3 Initial Load and Subsequent Loads

First execution:

- Build the initial Silver dataset from available Bronze history.
- Populate the initial Gold models.

Later executions:

- Process new or changed records.
- Preserve previously accepted data.
- Update existing records when required.
- Reprocess eligible quarantine records.
- Update affected Gold outputs.

A deliberate historical backfill or full rebuild can still process the full dataset.

---

# 13. Quarantine Recovery — Reprocessing Strategy

We have chosen Approach B: reprocess unresolved quarantine records rather than repeatedly rechecking all historical Bronze data.

## 13.1 Example: Missing Customer

BATCH_003 contains:

| order_id | customer_id |
|---|---|
| O101 | C001 |
| O102 | C099 |

C001 exists in Silver Customers.

C099 does not.

Therefore:

- O101 is accepted.
- O102 is stored in QUARANTINE_ORDERS with OPEN status.

## 13.2 Customer Arrives in Batch 004

The next Customer source delivers:

| customer_id | first_name |
|---|---|
| C099 | Kiran |

C099 is validated and accepted into SILVER_CUSTOMERS.

Now we do not need to scan all historical Orders.

We identify the newly accepted customer key C099.

Then we search the unresolved quarantine records for orders referencing C099.

O102 becomes eligible for reprocessing.

## 13.3 Recovery Process

1. Identify newly accepted Customer IDs.
2. Identify unresolved quarantined Orders referencing those IDs.
3. Revalidate the candidate records.
4. Check all other business rules.
5. Insert or merge valid records into SILVER_ORDERS.
6. Mark the quarantine record RESOLVED.
7. Record the resolution batch and timestamp.

The same process applies to missing Products and Order Items.

## 13.4 Reprocessing Folder

We maintain:

```text
intermediate/
│
└── reprocessing/
    ├── int_new_customer_keys.sql
    ├── int_new_product_keys.sql
    ├── int_orders_ready_for_reprocessing.sql
    └── int_order_items_ready_for_reprocessing.sql
```

These models identify records eligible for recovery.

The final updates to Silver and quarantine status require controlled persistent writes, using appropriate incremental MERGE logic or a Snowflake stored procedure/custom dbt operation where necessary.

We must ensure that a record is not inserted twice and that a resolved record does not return to OPEN without a new rejection event.

## 13.5 Important Dependency

If a Customer arrives without any new Orders, the reprocessing logic must still run.

Otherwise, older Orders waiting for that Customer would remain quarantined unnecessarily.

Similarly, newly arrived Products must trigger re-evaluation of relevant quarantined Order Items.

---

# 14. Gold Layer — Dimensional Modelling

Gold is designed for analytical consumption.

Silver contains trusted business entities and transactions.

Gold organizes them into dimensions, facts and aggregations.

## 14.1 Final Gold Structure

```text
ONLINE_ANALYTICS_DB
│
└── GOLD
    │
    ├── CUSTOMER
    │   ├── DIM_CUSTOMER
    │   └── AGG_CUSTOMER_METRICS
    │
    ├── PRODUCT
    │   ├── DIM_PRODUCT
    │   └── AGG_PRODUCT_METRICS
    │
    ├── ORDERS
    │   ├── FACT_ORDERS
    │   ├── FACT_ORDER_ITEMS
    │   └── AGG_ORDER_METRICS
    │
    ├── SHARED
    │   ├── DIM_DATE
    │   └── DIM_GEOGRAPHY
    │
    └── ENTERPRISE
        └── VW_ENTERPRISE_SALES
```

## 14.2 Customer Analytics

### DIM_CUSTOMER

Contains descriptive customer information.

Possible columns:

- customer_key
- customer_id
- customer_name
- customer_type
- membership_status
- city
- state
- country
- registration_date
- preferred_payment_method

`customer_key` is a warehouse surrogate key.

`customer_id` is the original business identifier.

SCD Type 2 can be introduced if historical customer changes must be tracked.

We will not automatically introduce SCD Type 2 for every attribute.

### AGG_CUSTOMER_METRICS

Contains customer-level analytical measures.

Possible metrics:

- Total orders.
- Total spending.
- Average order value.
- Last order date.
- Repeat purchase count.
- Customer lifetime value, with an agreed definition.

## 14.3 Product Analytics

### DIM_PRODUCT

Contains descriptive product information.

Possible columns:

- product_key
- product_id
- product_name
- brand
- category
- sub_category
- product_status
- launch_date

### AGG_PRODUCT_METRICS

Contains:

- Units sold.
- Total revenue.
- Number of orders containing the product.
- Average selling price.
- Revenue by category.
- Product performance.

## 14.4 Order Analytics

We maintain two facts because they represent different grains.

### FACT_ORDERS

**Grain:** One row per order.

Possible fields:

- order_key
- order_id
- customer_key
- order_date_key
- order_status
- payment_status
- shipping_fee
- order_discount
- tax_amount
- order_total_amount

### FACT_ORDER_ITEMS

**Grain:** One row per purchased product line.

Possible fields:

- order_item_key
- order_item_id
- order_id
- product_key
- order_date_key
- quantity
- unit_price
- item_discount
- item_tax
- line_total

The Order Item fact provides product-level transaction details.

The Order fact provides order-level transaction details.

We must not sum order-level amounts after joining them to multiple order item rows without accounting for the different grains.

## 14.5 Shared Dimensions

### DIM_DATE

A common date dimension can be used by multiple analytical models.

It can contain:

- Date key.
- Calendar date.
- Day.
- Month.
- Month name.
- Quarter.
- Year.
- Week.
- Weekend indicator.

### DIM_GEOGRAPHY

We can create this if our business reporting needs a reusable geographic hierarchy.

It can contain:

- Geography key.
- City.
- State.
- Country.
- Region.
- Territory.

For the initial design, city/state/country can remain attributes in Customer and Order data. A separate geography dimension should be introduced only when it adds analytical value.

A shared dimension is also called a conformed dimension because it provides consistent definitions across analytical areas.

## 14.6 Enterprise Analytics

### VW_ENTERPRISE_SALES

Combines the appropriate facts and dimensions to support cross-domain reporting.

Example questions:

- Revenue by customer segment.
- Revenue by product category.
- Sales by customer city.
- Top-selling categories by region.
- Customer purchasing trends.
- Product performance among different customer segments.

We should build Enterprise analytics from the correct facts and dimensions rather than blindly joining separate aggregation tables with different grains.

---

# 15. Power BI Architecture

Power BI consumes Gold-layer analytical models.

We will create an integrated semantic model with appropriate relationships and measures.

Recommended dashboard pages:

## Page 1: Customer Analytics

KPIs:
- Total customers.
- Active customers.
- Customer segments.
- Average customer spending.
- Repeat purchase rate.

Charts:
- Customers by city.
- Customers by membership status.
- Customer spending distribution.
- Customer purchase trends.

## Page 2: Product Analytics

KPIs:
- Total products.
- Total units sold.
- Total product revenue.
- Best-selling products.

Charts:
- Revenue by category.
- Units sold by product.
- Brand performance.
- Monthly product sales.

## Page 3: Order and Sales Analytics

KPIs:
- Total orders.
- Total revenue.
- Average order value.
- Completed orders.
- Cancelled orders.

Charts:
- Monthly revenue.
- Order status distribution.
- Payment method distribution.
- Sales trends.

## Page 4: Enterprise Analytics

KPIs:
- Overall revenue.
- Total customers.
- Total orders.
- Average order value.

Charts:
- Revenue by customer segment.
- Revenue by product category.
- Regional performance.
- Customer and product analysis.

Power BI relationships must preserve the fact-table grains.

We should avoid many-to-many relationships and ambiguous filter paths unless they are deliberately designed.

For financial measures, use the agreed definitions and avoid double-counting order-level amounts.

Power BI refresh is a separate operation. We must configure its schedule or trigger after successful Gold processing. Snowflake Tasks do not automatically refresh Power BI unless an integration or supported refresh mechanism is configured.

---

# 16. Complete dbt Execution Flow

The dbt project contains all three domains and the shared analytical layer.

We deploy one Snowflake dbt project object.

During development, we can selectively execute models using dbt selectors.

Examples:

```bash
dbt build --select path:models/staging/customer
```

```bash
dbt build --select path:models/silver/customer
```

```bash
dbt build --select path:models/gold
```

For the production batch execution, our initial recommendation is:

```bash
DBT_BATCH_ID=BATCH_003 dbt build --target prod
```

The exact mechanism for passing batch context to a Snowflake dbt project execution must be configured and tested. The project object must receive the equivalent variable/environment configuration supported by its deployment setup.

The complete build considers all selected models in dependency order.

However, incremental models process only the appropriate changes according to their SQL logic.

---

# 17. Final Snowflake Orchestration Architecture

We have agreed to use Snowflake Tasks for orchestration.

We do not need an external orchestrator for the initial project.

## 17.1 One-Time Setup

The following are created and deployed once initially:

1. Database and schemas.
2. Warehouse.
3. CSV file format.
4. Source stages.
5. Bronze tables.
6. Ingestion-control tables.
7. Four Bronze loading procedures.
8. Snowflake Task graph.
9. dbt project object.

These objects are not recreated for every batch.

When code changes, we redeploy the relevant procedures or dbt project files as required.

## 17.2 Task Architecture

We maintain:

- One root task.
- Four source-specific ingestion tasks.
- One downstream dbt task.

Conceptual structure:

```text
TASK_START_INGESTION
          |
          |
    ---------------------
    |        |          |
    |        |          |
 CUSTOMER  PRODUCT    ORDERS
  TASK      TASK       TASK
                       |
                  ORDER_ITEMS
                    TASK
    ---------------------
          |
          |
     TASK_DBT_BUILD
```

For clarity, the four ingestion tasks are parallel branches after the root task:

```text
                    ROOT TASK
                        |
        --------------------------------
        |          |          |        |
     CUSTOMER   PRODUCT    ORDERS   ORDER_ITEMS
       TASK       TASK      TASK       TASK
        |          |          |        |
        --------------------------------
                        |
                   DBT BUILD TASK
```

The root task starts the batch and establishes its Batch ID.

Each ingestion task calls its corresponding stored procedure.

The procedures check their source locations and load eligible new files.

If a source has no expected new file, its task records the skip/no-data result and completes successfully.

If an expected file is missing or a load fails, the batch must not proceed as though ingestion succeeded.

The downstream dbt task starts only after the required ingestion tasks have completed successfully.

## 17.3 Task Responsibilities

### TASK_START_INGESTION

- Start the scheduled delivery cycle.
- Create or register a unique Batch ID.
- Record the batch start time.
- Establish which source deliveries are expected.

### TASK_LOAD_CUSTOMERS

- Check Customer stage.
- Identify new eligible files.
- Call SP_LOAD_CUSTOMERS.
- Record load status.

### TASK_LOAD_PRODUCTS

- Check Product stage.
- Identify new eligible files.
- Call SP_LOAD_PRODUCTS.
- Record load status.

### TASK_LOAD_ORDERS

- Check Orders stage.
- Identify new eligible files.
- Call SP_LOAD_ORDERS.
- Record load status.

### TASK_LOAD_ORDER_ITEMS

- Check Order Items stage.
- Identify new eligible files.
- Call SP_LOAD_ORDER_ITEMS.
- Record load status.

### TASK_DBT_BUILD

- Wait for the required ingestion branches.
- Execute the deployed dbt project.
- Pass the current Batch ID.
- Build the full project using the production target.
- Update Silver and Gold models.
- Execute the configured tests.
- Record execution results.

The task graph should have correct parent-child relationships and should be resumed/enabled appropriately after creation.

## 17.4 Example Batch 003 Execution

Assume only Orders and Order Items arrive.

1. Root task starts BATCH_003.
2. Customer task checks its stage and skips.
3. Product task checks its stage and skips.
4. Orders task loads new order files.
5. Order Items task loads new order-item files.
6. All required ingestion branches complete successfully.
7. dbt build starts.
8. Customer and Product models execute according to their configured incremental logic.
9. Orders models process new/changed records.
10. Order Items models process new/changed records.
11. Quarantine logic identifies invalid references.
12. Reprocessing logic evaluates eligible unresolved records.
13. Gold models update.
14. Batch status is recorded.

## 17.5 Example Batch 004 Execution

Assume all four sources arrive.

1. Root task starts BATCH_004.
2. All four ingestion tasks find new files.
3. All four Bronze loading procedures execute.
4. The dbt build starts after successful ingestion.
5. Customer and Product Silver models process their updates.
6. Orders and Order Items validate against the latest accepted Customer and Product records.
7. Previously quarantined records referencing newly arrived customers/products are considered for recovery.
8. Gold models are updated.
9. Batch status is finalized.

---

# 18. Complete End-to-End Architecture Diagram

```text
                   SOURCE SYSTEMS
                         |
       -----------------------------------------
       |          |          |                |
    CUSTOMER   PRODUCT    ORDERS         ORDER ITEMS
       |          |          |                |
       -----------------------------------------
                         |
                   CSV FILES
                         |
                   SNOWFLAKE
                         |
                   SOURCE STAGES
                         |
                BRONZE INGESTION TASKS
                         |
              FOUR STORED PROCEDURES
                         |
                  BRONZE TABLES
                         |
       -----------------------------------------
       |          |          |                |
 RAW_CUSTOMERS RAW_PRODUCTS RAW_ORDERS RAW_ORDER_ITEMS
       |          |          |                |
       -----------------------------------------
                         |
                    dbt PROJECT
                         |
                    STAGING
                         |
                  INTERMEDIATE
                         |
             VALIDATION AND DEDUPLICATION
                         |
           --------------------------------
           |                              |
     ACCEPTED RECORDS                REJECTED RECORDS
           |                              |
         SILVER                       QUARANTINE
           |                              |
           |                     REPROCESSING WHEN
           |                     REFERENCES ARRIVE
           |                              |
           ----------- RECOVERY ----------
                         |
                    GOLD LAYER
                         |
       -----------------------------------------
       |          |          |                |
    CUSTOMER   PRODUCT     ORDERS        ENTERPRISE
    ANALYTICS  ANALYTICS  ANALYTICS       ANALYTICS
       |          |          |                |
       -----------------------------------------
                         |
                      POWER BI
                         |
                  BUSINESS REPORTS
```

---

# 19. Development and Production Approach

We will maintain a controlled development workflow.

## Development

- Developers work on their assigned domain folders.
- SQL changes are committed to GitHub.
- dbt models are tested in the development target.
- Model dependencies are validated.
- Pull requests are reviewed before production deployment.

## Production

- Approved code is deployed to the Snowflake dbt project object.
- Snowflake Tasks execute the production ingestion and transformation flow.
- Production data is stored in the agreed schemas.
- Execution results are monitored through Snowflake task history, ingestion-control records and dbt execution results.

One dbt project and one repository keep the three modules integrated while allowing different team members to work on separate folders.

---

# 20. Error Handling and Operational Monitoring

We should monitor errors at each stage.

### Ingestion errors

Examples:
- Missing file.
- Invalid CSV structure.
- Incorrect data types.
- Failed COPY INTO.
- Duplicate or unexpected file delivery.

### Silver errors

Examples:
- Missing customer ID.
- Duplicate product ID.
- Invalid order amount.
- Missing Customer reference.
- Missing Product reference.
- Missing parent Order.

### Gold errors

Examples:
- Incorrect dimension relationships.
- Duplicate fact grain.
- Incorrect aggregation.
- Financial reconciliation failures.

### Orchestration errors

Examples:
- Task failure.
- Stored procedure failure.
- dbt build failure.
- Incomplete batch.
- Power BI refresh failure.

We should maintain batch-level and file-level statuses so the team can identify exactly where a failure occurred.

A failed task must be safely retryable.

Retries must not duplicate Bronze, Silver, Gold or quarantine records.

---

# 21. Team Responsibilities

The project has three business domains, but all members work within one integrated platform.

A possible division:

| Team area | Main responsibilities |
|---|---|
| Customer domain | Customer source, staging, validation, Silver, customer Gold |
| Product domain | Product source, staging, validation, Silver, product Gold |
| Orders domain | Orders and Order Items, cross-domain validation, facts and sales Gold |
| Shared responsibilities | Snowflake setup, orchestration, integration, testing, Power BI, documentation |

If the team has exactly three members, the shared responsibilities can be divided according to each member's workload.

All members must understand the shared keys, batch handling, quarantine design and dependencies because their modules connect to one another.

---

# 22. Final Architecture Decisions

| Component | Final decision |
|---|---|
| Source design | Four independent CSV feeds |
| Business domains | Customer, Product, Orders |
| Order grain | One row per order |
| Order Item grain | One row per order line |
| Batch strategy | One global Batch ID per delivery |
| File detection | Automatic new-file identification |
| Bronze | Four raw tables |
| Ingestion | Four separate stored procedures |
| Orchestration | Snowflake Task graph |
| dbt project | One project for all domains |
| Staging | Separate staging models |
| Intermediate | Separate domain validation and deduplication models |
| Silver | Cleaned and integrated entity tables |
| Cross-domain validation | dbt joins and dependency graph |
| Quarantine | Four persistent source-specific tables |
| Quarantine status | OPEN and RESOLVED |
| Recovery | Reprocess only eligible unresolved records |
| Silver processing | Incremental MERGE where appropriate |
| Gold | Dimensions, facts and aggregations |
| Shared dimensions | Date and Geography when justified |
| Enterprise analytics | Cross-domain integrated models |
| BI | Power BI dashboards |
| Deployment | GitHub-controlled development and production |

---

# 23. Implementation Roadmap

We should implement the project in the following order.

**Phase 1 — Source Data Preparation**
- Finalize CSV schemas.
- Define primary and business keys.
- Define relationships.
- Generate realistic synthetic data.
- Create multiple batch deliveries.
- Include controlled data-quality issues.

**Phase 2 — Snowflake Foundation**
- Create database and schemas.
- Create warehouse.
- Create stages and file format.
- Create Bronze tables.
- Create ingestion-control tables.

**Phase 3 — Bronze Ingestion**
- Create four loading procedures.
- Implement automatic file detection.
- Add Batch ID handling.
- Implement file-level logging.
- Test initial and subsequent deliveries.

**Phase 4 — dbt Foundation**
- Configure the dbt project.
- Define Bronze sources.
- Create staging models.
- Configure schema and materialization rules.

**Phase 5 — Customer and Product Silver**
- Create intermediate models.
- Implement ranking and deduplication.
- Implement validations.
- Create accepted Silver outputs.
- Create persistent quarantine handling.

**Phase 6 — Orders Silver**
- Implement order-header validation.
- Implement order-item validation.
- Validate customer and product references.
- Separate valid and invalid records.
- Implement quarantine and recovery logic.

**Phase 7 — Gold**
- Create dimensions.
- Create facts.
- Create aggregations.
- Create shared dimensions where required.
- Create enterprise analytics.

**Phase 8 — Orchestration**
- Deploy the dbt project object.
- Create the root task.
- Create four ingestion child tasks.
- Create the downstream dbt task.
- Configure batch context.
- Test dependencies and retries.

**Phase 9 — Power BI**
- Connect to Gold.
- Create the semantic model.
- Configure relationships and measures.
- Build dashboards.
- Configure refresh.

**Phase 10 — End-to-End Testing**
- Initial load.
- Full second batch.
- Orders-only third batch.
- All-sources fourth batch.
- Missing Customer recovery.
- Missing Product recovery.
- Duplicate records.
- Invalid financial records.
- Task failure and retry.
- Historical data preservation.

---

# 24. Conclusion

The Online Shopping Analytics project is designed as a domain-based, batch-oriented analytical data platform.

Four independent source datasets feed Snowflake Bronze. Snowflake stored procedures load the source data, and Snowflake Tasks orchestrate the ingestion process.

One integrated dbt project transforms Bronze data through staging and intermediate models, validates the business entities, and creates trusted Silver data.

Invalid records are retained in source-specific quarantine tables with OPEN and RESOLVED statuses. When missing reference data arrives in a later batch, only the eligible unresolved records are reprocessed.

Gold provides dimensional models, facts and business aggregations. Enterprise analytics combines the three domains for cross-business reporting.

Finally, Power BI consumes Gold data to deliver customer, product, order and enterprise dashboards.

The architecture is designed to support:

- Independent business domains.
- Incremental batch processing.
- Reliable source traceability.
- Cross-domain data validation.
- Recoverable rejected records.
- Reusable analytical dimensions.
- Integrated business reporting.
- Controlled development and production deployment.

**The central design principle is that we preserve the source data, validate each business domain independently, integrate related transactions carefully, and expose only trusted business data to the analytical layer.**