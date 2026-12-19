
{{
    config(
        materialized='table'
    )
}}

WITH customer_snapshot AS (

    SELECT
        CUSTOMER_ID,
        CUSTOMER_NAME,
        GENDER,
        DATE_OF_BIRTH,
        EMAIL,
        CITY,
        STATE,
        POSTAL_CODE,
        REGISTRATION_DATE,
        PREFERRED_PAYMENT_METHOD,
        LAST_UPDATED_AT,
        DBT_VALID_FROM,
        DBT_VALID_TO,
        DBT_SCD_ID

    FROM {{ ref('snap_customers') }}

),

customer_dimension AS (

    SELECT
        cs.DBT_SCD_ID AS CUSTOMER_KEY,

        cs.CUSTOMER_ID,
        cs.CUSTOMER_NAME,
        cs.GENDER,
        cs.DATE_OF_BIRTH,
        cs.EMAIL,
        cs.CITY,
        cs.STATE,
        cs.POSTAL_CODE,

        cs.REGISTRATION_DATE,
        dd.DATE_KEY AS REGISTRATION_DATE_KEY,

        cs.PREFERRED_PAYMENT_METHOD,

        cs.LAST_UPDATED_AT,

        cs.DBT_VALID_FROM AS EFFECTIVE_FROM,
        cs.DBT_VALID_TO AS EFFECTIVE_TO,

        CASE
            WHEN cs.DBT_VALID_TO IS NULL THEN TRUE
            ELSE FALSE
        END AS IS_CURRENT

    FROM customer_snapshot cs

    LEFT JOIN {{ ref('dim_date') }} dd
        ON cs.REGISTRATION_DATE = dd.FULL_DATE

)

SELECT *
FROM customer_dimension
