
SELECT
    * EXCLUDE (ROW_NUM)

FROM {{ ref('int_orders_ranked') }}

WHERE ROW_NUM = 1
