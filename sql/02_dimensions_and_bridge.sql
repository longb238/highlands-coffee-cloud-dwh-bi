-- ============================================================================
-- 02. ANALYTICS SCHEMA, KIMBALL DIMENSIONS & RECIPE BRIDGE TABLE
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS `highlands_analytics`
OPTIONS(location="asia-southeast1");

-- 1. Dimension: Store (with Same-Store YoY cohort classification)
CREATE OR REPLACE TABLE `highlands_analytics.dim_store` AS
SELECT
    store_id,
    store_label,
    city,
    store_format,
    opened_date,
    seating_capacity,
    open_hour,
    close_hour,
    CASE
        WHEN opened_date < DATE('2025-01-01') THEN 'Same-store (Mở trước 2025)'
        ELSE 'Cửa hàng mở mới (Trong kỳ)'
    END AS store_cohort_group
FROM `highlands_raw.stores`;

-- 2. Dimension: Customer
CREATE OR REPLACE TABLE `highlands_analytics.dim_customer` AS
SELECT
    customer_id,
    customer_label,
    home_city,
    registered_date,
    acquisition_channel
FROM `highlands_raw.customers`;

-- 3. Dimension: Product
CREATE OR REPLACE TABLE `highlands_analytics.dim_product` AS
SELECT
    product_id,
    product_name,
    size,
    category,
    reference_price_ex_vat_vnd,
    product_type
FROM `highlands_raw.products`;

-- 4. Dimension: Ingredient
CREATE OR REPLACE TABLE `highlands_analytics.dim_ingredient` AS
SELECT
    ingredient_id,
    ingredient_name,
    base_unit,
    reference_unit_cost_vnd,
    is_perishable
FROM `highlands_raw.ingredients`;

-- 5. Dimension: Promotion
CREATE OR REPLACE TABLE `highlands_analytics.dim_promotion` AS
SELECT
    promotion_id,
    promotion_name,
    start_date,
    end_date,
    eligible_channel,
    start_hour,
    end_hour,
    member_only,
    discount_rate
FROM `highlands_raw.promotions`;

-- 6. Dimension: Date Spine (2025-01-01 to 2026-06-30)
CREATE OR REPLACE TABLE `highlands_analytics.dim_date` AS
SELECT
    date_day AS date,
    EXTRACT(YEAR FROM date_day) AS year,
    EXTRACT(MONTH FROM date_day) AS month,
    FORMAT_DATE('%Y-%m', date_day) AS year_month,
    EXTRACT(QUARTER FROM date_day) AS quarter,
    FORMAT_DATE('Q%Q/%Y', date_day) AS year_quarter,
    EXTRACT(DAY FROM date_day) AS day,
    FORMAT_DATE('%A', date_day) AS day_of_week_name,
    EXTRACT(DAYOFWEEK FROM date_day) AS day_of_week,
    CASE
        WHEN EXTRACT(DAYOFWEEK FROM date_day) IN (1, 7) THEN TRUE
        ELSE FALSE
    END AS is_weekend
FROM UNNEST(GENERATE_DATE_ARRAY(DATE('2025-01-01'), DATE('2026-06-30'), INTERVAL 1 DAY)) AS date_day;

-- 7. Bridge: Product Recipes (Resolves M:N between Products and Ingredients)
CREATE OR REPLACE TABLE `highlands_analytics.bridge_product_recipes` AS
SELECT
    recipe_line_id,
    product_id,
    ingredient_id,
    quantity_per_unit
FROM `highlands_raw.product_recipes`;