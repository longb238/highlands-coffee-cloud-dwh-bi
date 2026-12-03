-- ============================================================================
-- 04. AGGREGATED DATA MART: mart_store_day (GRAIN-MISMATCH RESOLUTION)
-- Pre-aggregates POS orders, item COGS & inventory waste to Store-Day grain
-- before joining daily fixed OPEX to prevent fan-out inflation.
-- ============================================================================

CREATE OR REPLACE TABLE `highlands_analytics.mart_store_day` AS
WITH daily_orders AS (
    SELECT
        store_id,
        DATE(ordered_at) AS activity_date,
        COUNT(DISTINCT CASE WHEN order_status IN ('completed', 'refunded') THEN order_id END) AS fulfilled_orders,
        COUNT(DISTINCT CASE WHEN order_status = 'voided' THEN order_id END) AS void_orders,
        COUNT(DISTINCT order_id) AS total_orders,
        SUM(CASE WHEN order_status != 'voided' THEN gross_sales_vnd ELSE 0 END) AS gross_sales_vnd,
        SUM(CASE WHEN order_status != 'voided' THEN discount_vnd ELSE 0 END) AS discount_vnd,
        SUM(CASE WHEN order_status != 'voided' THEN captured_ex_vat_vnd ELSE 0 END) AS captured_ex_vat_vnd,
        SUM(refund_vnd) AS refund_vnd,
        SUM(CASE WHEN order_status != 'voided' THEN net_sales_vnd ELSE 0 END) AS net_sales_vnd,
        SUM(delivery_platform_fee_vnd) AS delivery_platform_fee_vnd
    FROM `highlands_analytics.fact_orders`
    GROUP BY store_id, DATE(ordered_at)
),
daily_items AS (
    SELECT
        fo.store_id,
        DATE(fo.ordered_at) AS activity_date,
        SUM(foi.prepared_quantity) AS prepared_units,
        SUM(foi.ingredient_cogs_vnd) AS ingredient_cogs_vnd
    FROM `highlands_analytics.fact_order_items` foi
    JOIN `highlands_analytics.fact_orders` fo
        ON foi.order_id = fo.order_id
    WHERE fo.order_status != 'voided'
    GROUP BY 1, 2
),
daily_inventory AS (
    SELECT
        store_id,
        activity_date,
        SUM(waste_cost_vnd) AS waste_cost_vnd,
        SUM(adjustment_value_vnd) AS adjustment_value_vnd,
        SUM(stockout_minutes) AS stockout_minutes
    FROM `highlands_analytics.fact_inventory_daily`
    GROUP BY 1, 2
)
SELECT
    sdo.store_day_id,
    sdo.store_id,
    sdo.activity_date,
    sdo.is_open,
    sdo.open_minutes,
    sdo.peak_staff_hours,
    sdo.offpeak_staff_hours,
    sdo.paid_staff_hours,
    sdo.labor_cost_vnd,
    sdo.rent_cost_vnd,
    sdo.utilities_cost_vnd,
    sdo.local_marketing_cost_vnd,
    sdo.target_net_sales_vnd,
    IFNULL(dos.fulfilled_orders, 0) AS fulfilled_orders,
    IFNULL(dos.void_orders, 0) AS void_orders,
    IFNULL(dos.total_orders, 0) AS total_orders,
    IFNULL(dos.gross_sales_vnd, 0) AS gross_sales_vnd,
    IFNULL(dos.discount_vnd, 0) AS discount_vnd,
    IFNULL(dos.captured_ex_vat_vnd, 0) AS captured_ex_vat_vnd,
    IFNULL(dos.refund_vnd, 0) AS refund_vnd,
    IFNULL(dos.net_sales_vnd, 0) AS net_sales_vnd,
    IFNULL(dos.delivery_platform_fee_vnd, 0) AS delivery_platform_fee_vnd,
    IFNULL(dis.prepared_units, 0) AS prepared_units,
    IFNULL(dis.ingredient_cogs_vnd, 0) AS ingredient_cogs_vnd,
    IFNULL(daiv.waste_cost_vnd, 0) AS waste_cost_vnd,
    IFNULL(daiv.adjustment_value_vnd, 0) AS adjustment_value_vnd,
    IFNULL(daiv.stockout_minutes, 0) AS stockout_minutes,
    (
          IFNULL(dos.net_sales_vnd, 0)
        - IFNULL(dis.ingredient_cogs_vnd, 0)
        - IFNULL(daiv.waste_cost_vnd, 0)
        + IFNULL(daiv.adjustment_value_vnd, 0)
        - IFNULL(dos.delivery_platform_fee_vnd, 0)
        - sdo.labor_cost_vnd
        - sdo.rent_cost_vnd
        - sdo.utilities_cost_vnd
        - sdo.local_marketing_cost_vnd
    ) AS store_contribution_vnd
FROM `highlands_raw.store_daily_operations` sdo
LEFT JOIN daily_orders dos
    ON sdo.store_id = dos.store_id
    AND sdo.activity_date = dos.activity_date
LEFT JOIN daily_items dis
    ON sdo.store_id = dis.store_id
    AND sdo.activity_date = dis.activity_date
LEFT JOIN daily_inventory daiv
    ON sdo.store_id = daiv.store_id
    AND sdo.activity_date = daiv.activity_date; 