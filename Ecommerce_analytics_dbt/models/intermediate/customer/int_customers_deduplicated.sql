
SELECT
    * EXCLUDE (ROW_NUM)

FROM {{ ref('int_customers_ranked') }}

WHERE ROW_NUM = 1
