
WITH incomplete_orders AS (
    SELECT DISTINCT ORDER_ID
    FROM {{ ref('quarantine_order_items') }}
    WHERE QUARANTINE_STATUS = 'OPEN'
      AND REJECTION_TYPE = 'PENDING_REFERENCE'
),

order_item_totals AS (
    SELECT
        ORDER_ID,
        SUM(
            QUANTITY * UNIT_PRICE
            - ITEM_DISCOUNT
            + ITEM_TAX
        ) AS ITEMS_TOTAL
    FROM {{ ref('silver_order_items') }}
    GROUP BY ORDER_ID
),

order_reconciliation AS (
    SELECT
        o.ORDER_ID,
        o.TOTAL_ORDER_AMOUNT AS SOURCE_ORDER_TOTAL,
        COALESCE(i.ITEMS_TOTAL, 0)
            + o.SHIPPING_FEE
            - o.DISCOUNT_AMOUNT
            + o.TAX_AMOUNT AS CALCULATED_ORDER_TOTAL
    FROM {{ ref('silver_orders') }} o
    LEFT JOIN order_item_totals i
        ON o.ORDER_ID = i.ORDER_ID
    WHERE NOT EXISTS (
        SELECT 1
        FROM incomplete_orders p
        WHERE p.ORDER_ID = o.ORDER_ID
    )
)

SELECT
    ORDER_ID,
    SOURCE_ORDER_TOTAL,
    CALCULATED_ORDER_TOTAL,
    SOURCE_ORDER_TOTAL - CALCULATED_ORDER_TOTAL AS DIFFERENCE
FROM order_reconciliation
WHERE ABS(
    SOURCE_ORDER_TOTAL - CALCULATED_ORDER_TOTAL
) > 0.01
