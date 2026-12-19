/*=============================================================================
  E-COMMERCE ANALYTICS
  SCRIPT 01: CREATE BRONZE RAW TABLES

  Infrastructure follows the already-executed E_setup.ipynb:
    Database : ECOMMERCE_ANALYTICS_DB
    Schema   : BRONZE
    Warehouse: E_COMMERCE_ANALYTICS_WH

  Design:
    - Preserve source business values as VARCHAR in the raw landing layer.
    - Add metadata required for batch lineage and orchestration.
    - Do not perform business transformations or deduplication in Bronze.
=============================================================================*/

USE WAREHOUSE E_COMMERCE_ANALYTICS_WH;
USE DATABASE ECOMMERCE_ANALYTICS_DB;
USE SCHEMA BRONZE;

-- 1. Raw Customers
CREATE TABLE IF NOT EXISTS ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_CUSTOMERS (
    CUSTOMER_ID                 VARCHAR(100),
    CUSTOMER_NAME               VARCHAR(500),
    GENDER                      VARCHAR(100),
    DATE_OF_BIRTH                VARCHAR(100),
    EMAIL                       VARCHAR(500),
    CITY                        VARCHAR(250),
    STATE                       VARCHAR(250),
    POSTAL_CODE                 VARCHAR(100),
    REGISTRATION_DATE           VARCHAR(100),
    PREFERRED_PAYMENT_METHOD    VARCHAR(250),
    LAST_UPDATED_AT             VARCHAR(100),

    -- Ingestion metadata
    BATCH_ID                    VARCHAR(50),
    SOURCE_FILE_NAME            VARCHAR(500),
    LOADED_AT                   TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    SOURCE_ROW_NUMBER           NUMBER(38,0),
    INGESTION_RUN_ID             VARCHAR(100)
);

-- 2. Raw Products
CREATE TABLE IF NOT EXISTS ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_PRODUCTS (
    PRODUCT_ID                  VARCHAR(100),
    PRODUCT_NAME                VARCHAR(500),
    BRAND                       VARCHAR(250),
    CATEGORY                    VARCHAR(250),
    SUB_CATEGORY                VARCHAR(250),
    COST_PRICE                  VARCHAR(100),
    SELLING_PRICE               VARCHAR(100),
    LAUNCH_DATE                 VARCHAR(100),
    WARRANTY_MONTHS             VARCHAR(100),
    LAST_UPDATED_AT             VARCHAR(100),

    -- Ingestion metadata
    BATCH_ID                    VARCHAR(50),
    SOURCE_FILE_NAME            VARCHAR(500),
    LOADED_AT                   TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    SOURCE_ROW_NUMBER           NUMBER(38,0),
    INGESTION_RUN_ID             VARCHAR(100)
);

-- 3. Raw Orders
CREATE TABLE IF NOT EXISTS ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDERS (
    ORDER_ID                    VARCHAR(100),
    CUSTOMER_ID                 VARCHAR(100),
    ORDER_DATE                  VARCHAR(100),
    ORDER_STATUS                VARCHAR(150),
    PAYMENT_STATUS              VARCHAR(150),
    PAYMENT_METHOD              VARCHAR(250),
    SHIPPING_CITY               VARCHAR(250),
    SHIPPING_STATE              VARCHAR(250),
    SHIPPING_POSTAL_CODE        VARCHAR(100),
    SHIPPING_FEE                VARCHAR(100),
    DISCOUNT_AMOUNT             VARCHAR(100),
    ORDER_CHANNEL               VARCHAR(150),
    TAX_AMOUNT                  VARCHAR(100),
    TOTAL_ORDER_AMOUNT          VARCHAR(100),
    CURRENCY_CODE               VARCHAR(20),
    ORDER_UPDATED_AT            VARCHAR(100),

    -- Ingestion metadata
    BATCH_ID                    VARCHAR(50),
    SOURCE_FILE_NAME            VARCHAR(500),
    LOADED_AT                   TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    SOURCE_ROW_NUMBER           NUMBER(38,0),
    INGESTION_RUN_ID             VARCHAR(100)
);

-- 4. Raw Order Items
CREATE TABLE IF NOT EXISTS ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDER_ITEMS (
    ORDER_ITEM_ID               VARCHAR(100),
    ORDER_ID                    VARCHAR(100),
    PRODUCT_ID                  VARCHAR(100),
    QUANTITY                    VARCHAR(100),
    UNIT_PRICE                  VARCHAR(100),
    ITEM_DISCOUNT               VARCHAR(100),
    ITEM_TAX                    VARCHAR(100),

    -- Ingestion metadata
    BATCH_ID                    VARCHAR(50),
    SOURCE_FILE_NAME            VARCHAR(500),
    LOADED_AT                   TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    SOURCE_ROW_NUMBER           NUMBER(38,0),
    INGESTION_RUN_ID             VARCHAR(100)
);

-- 5. Verify the four raw tables were created.
SHOW TABLES IN SCHEMA ECOMMERCE_ANALYTICS_DB.BRONZE;

-- 6. Inspect table definitions (run individually if preferred).
DESC TABLE ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_CUSTOMERS;
DESC TABLE ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_PRODUCTS;
DESC TABLE ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDERS;
DESC TABLE ECOMMERCE_ANALYTICS_DB.BRONZE.RAW_ORDER_ITEMS;
