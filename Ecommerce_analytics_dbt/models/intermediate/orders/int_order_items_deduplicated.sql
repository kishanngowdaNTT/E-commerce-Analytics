
SELECT
    * EXCLUDE (ROW_NUM)

FROM {{ ref('int_order_items_ranked') }}

WHERE ROW_NUM = 1
