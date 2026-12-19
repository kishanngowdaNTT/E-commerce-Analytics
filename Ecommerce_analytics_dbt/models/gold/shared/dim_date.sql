
{{
    config(
        materialized='table'
    )
}}

WITH all_business_dates AS (

    SELECT REGISTRATION_DATE AS BUSINESS_DATE
    FROM {{ ref('silver_customers') }}
    WHERE REGISTRATION_DATE IS NOT NULL

    UNION ALL

    SELECT LAUNCH_DATE AS BUSINESS_DATE
    FROM {{ ref('silver_products') }}
    WHERE LAUNCH_DATE IS NOT NULL

    UNION ALL

    SELECT ORDER_DATE AS BUSINESS_DATE
    FROM {{ ref('silver_orders') }}
    WHERE ORDER_DATE IS NOT NULL

),

date_range AS (

    SELECT
        DATE_FROM_PARTS(
            YEAR(MIN(BUSINESS_DATE)), 1, 1
        ) AS MIN_DATE,

        DATE_FROM_PARTS(
            YEAR(MAX(BUSINESS_DATE)), 12, 31
        ) AS MAX_DATE

    FROM all_business_dates

),

date_spine AS (

    SELECT
        DATEADD(
            DAY,
            ROW_NUMBER() OVER (ORDER BY SEQ4()) - 1,
            MIN_DATE
        )::DATE AS FULL_DATE

    FROM date_range,
         TABLE(GENERATOR(ROWCOUNT => 10000))

    QUALIFY FULL_DATE <= MAX_DATE

),

date_dimension AS (

    SELECT
        TO_NUMBER(TO_CHAR(FULL_DATE, 'YYYYMMDD')) AS DATE_KEY,

        FULL_DATE,

        DAY(FULL_DATE) AS DAY,

        DAYNAME(FULL_DATE) AS DAY_NAME,

        DAYOFWEEKISO(FULL_DATE) AS DAY_OF_WEEK,

        WEEKISO(FULL_DATE) AS WEEK_OF_YEAR,

        MONTH(FULL_DATE) AS MONTH,

        MONTHNAME(FULL_DATE) AS MONTH_NAME,

        QUARTER(FULL_DATE) AS QUARTER,

        YEAR(FULL_DATE) AS YEAR,

        TO_CHAR(FULL_DATE, 'YYYY-MM') AS YEAR_MONTH,

        CASE
            WHEN DAYOFWEEKISO(FULL_DATE) IN (6, 7)
                THEN TRUE
            ELSE FALSE
        END AS IS_WEEKEND,

        CASE
            WHEN FULL_DATE = DATE_TRUNC('MONTH', FULL_DATE)
                THEN TRUE
            ELSE FALSE
        END AS IS_MONTH_START,

        CASE
            WHEN FULL_DATE = LAST_DAY(FULL_DATE)
                THEN TRUE
            ELSE FALSE
        END AS IS_MONTH_END

    FROM date_spine

)

SELECT *
FROM date_dimension
