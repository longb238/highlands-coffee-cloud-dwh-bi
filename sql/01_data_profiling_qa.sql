-- ============================================================================
-- 01. DATA PROFILING & QUALITY ASSURANCE AUDITS (6 CHECKS ON RAW LAYER)
-- ============================================================================

-- 1. Check row counts against source manifest (Expected: 1,464,312 total rows)
SELECT 'stores' AS table_name, COUNT(1) AS row_count, 12 AS expected_rows FROM `highlands_raw.stores`
UNION ALL SELECT 'customers', COUNT(1), 18000 FROM `highlands_raw.customers`
UNION ALL SELECT 'ingredients', COUNT(1), 12 FROM `highlands_raw.ingredients`
UNION ALL SELECT 'products', COUNT(1), 21 FROM `highlands_raw.products`
UNION ALL SELECT 'product_recipes', COUNT(1), 70 FROM `highlands_raw.product_recipes`
UNION ALL SELECT 'promotions', COUNT(1), 4 FROM `highlands_raw.promotions`
UNION ALL SELECT 'orders', COUNT(1), 549390 FROM `highlands_raw.orders`
UNION ALL SELECT 'order_items', COUNT(1), 827006 FROM `highlands_raw.order_items`
UNION ALL SELECT 'inventory_daily', COUNT(1), 64428 FROM `highlands_raw.inventory_daily`
UNION ALL SELECT 'store_daily_operations', COUNT(1), 5369 FROM `highlands_raw.store_daily_operations`;

-- 2. Check Primary Key uniqueness across operational & transactional tables
SELECT 'orders' AS tbl, COUNT(1) - COUNT(DISTINCT order_id) AS duplicate_pk
FROM `highlands_raw.orders`
UNION ALL
SELECT 'order_items', COUNT(1) - COUNT(DISTINCT order_item_id)
FROM `highlands_raw.order_items`
UNION ALL
SELECT 'inventory_daily', COUNT(1) - COUNT(DISTINCT inventory_day_id)
FROM `highlands_raw.inventory_daily`
UNION ALL
SELECT 'store_daily_operations', COUNT(1) - COUNT(DISTINCT store_day_id)
FROM `highlands_raw.store_daily_operations`;

-- 3. Profile business-valid missing values (Walk-in guests, non-promo, voided orders)
SELECT
    COUNT(1) AS total_orders,
    COUNTIF(customer_id IS NULL) AS null_customer_id,
    COUNTIF(promotion_id IS NULL) AS null_promotion_id,
    COUNTIF(ready_at IS NULL) AS null_ready_at,
    COUNTIF(refunded_at IS NULL) AS null_refunded_at,
    COUNTIF(voided_at IS NULL) AS null_voided_at
FROM `highlands_raw.orders`;

-- 4. Check referential integrity (Orphan Foreign Keys)
SELECT COUNT(1) AS orphan_orders_store
FROM `highlands_raw.orders` o
LEFT JOIN `highlands_raw.stores` s ON o.store_id = s.store_id
WHERE s.store_id IS NULL;

SELECT COUNT(1) AS orphan_orders_customer
FROM `highlands_raw.orders` o
LEFT JOIN `highlands_raw.customers` c ON o.customer_id = c.customer_id
WHERE o.customer_id IS NOT NULL AND c.customer_id IS NULL;

SELECT COUNT(1) AS orphan_items_product
FROM `highlands_raw.order_items` oi
LEFT JOIN `highlands_raw.products` p ON oi.product_id = p.product_id
WHERE p.product_id IS NULL;

SELECT COUNT(1) AS orphan_inv_ingredient
FROM `highlands_raw.inventory_daily` inv
LEFT JOIN `highlands_raw.ingredients` i ON inv.ingredient_id = i.ingredient_id
WHERE i.ingredient_id IS NULL;

-- 5. Validate event chronology & order status business logic
SELECT
    COUNTIF(ready_at < ordered_at) AS ready_before_order,
    COUNTIF(voided_at < ordered_at) AS void_before_order,
    COUNTIF(refunded_at < ordered_at) AS refund_before_order,
    COUNTIF(ordered_at > TIMESTAMP('2026-07-01 00:00:00')) AS order_after_snapshot,
    COUNTIF(order_status = 'voided' AND captured_ex_vat_vnd > 0) AS void_with_revenue,
    COUNTIF(order_status = 'voided' AND ready_at IS NOT NULL) AS void_with_ready_time
FROM `highlands_raw.orders`;

-- 6. Reconcile daily inventory ledger & cross-day opening/closing continuity
WITH inv_reconcile AS (
    SELECT
        inventory_day_id,
        store_id,
        ingredient_id,
        activity_date,
        opening_qty,
        closing_qty,
        (opening_qty + received_qty - recipe_usage_qty - waste_qty + adjustment_qty - closing_qty) AS diff,
        LAG(closing_qty) OVER (
            PARTITION BY store_id, ingredient_id
            ORDER BY activity_date
        ) AS prev_day_closing
    FROM `highlands_raw.inventory_daily`
)
SELECT
    COUNT(1) AS total_checked_rows,
    COUNTIF(diff <> 0) AS broken_formula_rows,
    COUNTIF(prev_day_closing IS NOT NULL AND opening_qty <> prev_day_closing) AS broken_continuity_rows
FROM inv_reconcile;