
{% snapshot snap_customers %}

{{
    config(
        target_schema='DBT_SNAPSHOTS',
        unique_key='CUSTOMER_ID',
        strategy='timestamp',
        updated_at='LAST_UPDATED_AT'
    )
}}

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
    LAST_UPDATED_AT

FROM {{ ref('silver_customers') }}

{% endsnapshot %}
