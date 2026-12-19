
SELECT
    * EXCLUDE (ROW_NUM)

FROM {{ ref('int_products_ranked') }}

WHERE ROW_NUM = 1
