-- ============================================================================
-- 03. KIMBALL FACT TABLES (ORDER, LINE-ITEM & DAILY INVENTORY GRAINS)
-- ============================================================================

-- 1. Fact Orders (Grain: 1 row per POS/Delivery order)
CREATE OR REPLACE TABLE `highlands_analytics.fact_orders` AS
SELECT
    order_id,
    store_id,
    customer_id,
    promotion_id,
    ordered_at,
    DATE(ordered_at) AS order_date,
    EXTRACT(HOUR FROM ordered_at) AS order_hour,
    ready_at,
    order_status,
    LOWER(TRIM(order_channel_raw)) AS order_channel,
    gross_sales_vnd,
    discount_vnd,
    captured_ex_vat_vnd,
    refund_vnd,
    net_sales_vnd,
    delivery_platform_fee_vnd,
    refunded_at,
    voided_at,
    IF(customer_id IS NULL, 'Walk-in', 'Member') AS customer_segment,
    IF(promotion_id IS NULL, 'Non-promotion', 'Promotion') AS promotion_segment,
    IF(
        order_status != 'voided' AND ready_at IS NOT NULL,
        TIMESTAMP_DIFF(ready_at, ordered_at, SECOND) / 60.0,
        NULL
    ) AS prep_time_minutes
FROM `highlands_raw.orders`;

-- 2. Fact Order Items (Grain: 1 row per item line within an order)
CREATE OR REPLACE TABLE `highlands_analytics.fact_order_items` AS
SELECT
    order_item_id,
    order_id,
    product_id,
    ordered_quantity,
    prepared_quantity,
    unit_price_ex_vat_vnd,
    gross_sales_vnd,
    discount_vnd,
    refund_vnd,
    net_sales_vnd,
    ingredient_cogs_vnd
FROM `highlands_raw.order_items`;

-- 3. Fact Inventory Daily (Grain: 1 row per store - date - ingredient)
CREATE OR REPLACE TABLE `highlands_analytics.fact_inventory_daily` AS
SELECT
    inventory_day_id,
    store_id,
    activity_date,
    ingredient_id,
    opening_qty,
    received_qty,
    recipe_usage_qty,
    waste_qty,
    adjustment_qty,
    closing_qty,
    unit_cost_vnd,
    waste_cost_vnd,
    adjustment_value_vnd,
    stockout_minutes,
    stockout_started_at,
    stockout_ended_at,
    (recipe_usage_qty * unit_cost_vnd) AS recipe_usage_cost_vnd
FROM `highlands_raw.inventory_daily`;