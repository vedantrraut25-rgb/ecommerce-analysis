-- Clean views and analytical order fact table built from raw_* tables.
-- Keeps raw_* untouched and avoids order_items x order_payments fan-out joins
-- by aggregating items and payments separately to order_id grain first.

USE ecommerce_intelligence;

-- 1. Orders with lifecycle validation flags and delivery SLA metrics
CREATE OR REPLACE VIEW vw_clean_orders AS
SELECT
  o.order_id,
  o.customer_id,
  o.order_status,
  o.order_purchase_timestamp,
  DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m-01') AS order_month,
  o.order_approved_at,
  o.order_delivered_carrier_date,
  o.order_delivered_customer_date,
  o.order_estimated_delivery_date,
  CASE WHEN o.order_status = 'delivered' THEN 1 ELSE 0 END AS is_delivered,

  -- Timeline anomaly flags identified in Task 2 (01_data_profile.ipynb)
  CASE
    WHEN o.order_approved_at IS NOT NULL
     AND o.order_approved_at < o.order_purchase_timestamp
    THEN 1 ELSE 0
  END AS has_approval_before_purchase,
  CASE
    WHEN o.order_approved_at IS NOT NULL
     AND o.order_delivered_carrier_date IS NOT NULL
     AND o.order_delivered_carrier_date < o.order_approved_at
    THEN 1 ELSE 0
  END AS has_carrier_before_approval,
  CASE
    WHEN o.order_delivered_carrier_date IS NOT NULL
     AND o.order_delivered_customer_date IS NOT NULL
     AND o.order_delivered_customer_date < o.order_delivered_carrier_date
    THEN 1 ELSE 0
  END AS has_delivery_before_carrier,

  -- Delivery duration only when customer delivery timestamp is present and non-negative vs purchase
  CASE
    WHEN o.order_delivered_customer_date IS NOT NULL
     AND o.order_delivered_customer_date >= o.order_purchase_timestamp
    THEN ROUND(TIMESTAMPDIFF(HOUR, o.order_purchase_timestamp, o.order_delivered_customer_date) / 24.0, 2)
    ELSE NULL
  END AS delivery_days,

  -- Positive = delivered early; negative = delivered after estimated date
  CASE
    WHEN o.order_delivered_customer_date IS NOT NULL
    THEN DATEDIFF(DATE(o.order_estimated_delivery_date), DATE(o.order_delivered_customer_date))
    ELSE NULL
  END AS estimated_vs_actual_days,

  CASE
    WHEN o.order_delivered_customer_date IS NOT NULL
     AND DATE(o.order_delivered_customer_date) > DATE(o.order_estimated_delivery_date)
    THEN 1
    WHEN o.order_delivered_customer_date IS NOT NULL
    THEN 0
    ELSE NULL
  END AS is_late_delivery
FROM raw_orders o;

-- 2. Products with English category fallback for the 2 untranslated Portuguese categories
--    ('pc_gamer', 'portateis_cozinha_e_preparadores_de_alimentos') and missing categories
CREATE OR REPLACE VIEW vw_clean_products AS
SELECT
  p.product_id,
  p.product_category_name AS product_category_pt,
  COALESCE(
    t.product_category_name_english,
    NULLIF(p.product_category_name, ''),
    'uncategorized'
  ) AS product_category_clean,
  CASE
    WHEN p.product_category_name IS NULL OR p.product_category_name = '' THEN 'missing'
    WHEN t.product_category_name_english IS NOT NULL THEN 'translated'
    ELSE 'untranslated_pt'
  END AS category_translation_status,
  p.product_name_lenght,
  p.product_description_lenght,
  p.product_photos_qty,
  p.product_weight_g,
  p.product_length_cm,
  p.product_height_cm,
  p.product_width_cm,
  CASE
    WHEN p.product_weight_g IS NULL
      OR p.product_length_cm IS NULL
      OR p.product_height_cm IS NULL
      OR p.product_width_cm IS NULL
    THEN 1 ELSE 0
  END AS has_missing_dimensions
FROM raw_products p
LEFT JOIN raw_category_translation t
  ON p.product_category_name = t.product_category_name;

-- 3. Order items enriched with clean product category
CREATE OR REPLACE VIEW vw_order_items_enriched AS
SELECT
  oi.order_id,
  oi.order_item_id,
  oi.product_id,
  oi.seller_id,
  oi.shipping_limit_date,
  oi.price AS item_price,
  oi.freight_value,
  (oi.price + oi.freight_value) AS gross_item_value,
  cp.product_category_pt,
  cp.product_category_clean,
  cp.category_translation_status
FROM raw_order_items oi
LEFT JOIN vw_clean_products cp
  ON oi.product_id = cp.product_id;

-- 4. Order-level item summary (prevents 1:N join duplication with payments)
CREATE OR REPLACE VIEW vw_order_items_summary AS
SELECT
  oi.order_id,
  COUNT(*) AS item_count,
  COUNT(DISTINCT oi.product_id) AS distinct_product_count,
  COUNT(DISTINCT oi.seller_id) AS distinct_seller_count,
  ROUND(SUM(oi.price), 2) AS items_revenue,
  ROUND(SUM(oi.freight_value), 2) AS freight_revenue,
  ROUND(SUM(oi.price + oi.freight_value), 2) AS gross_order_value
FROM raw_order_items oi
GROUP BY oi.order_id;

-- 5. Order-level payment summary (1 row per order_id)
CREATE OR REPLACE VIEW vw_order_payments_summary AS
SELECT
  op.order_id,
  ROUND(SUM(op.payment_value), 2) AS total_payment_value,
  COUNT(*) AS payment_count,
  MAX(op.payment_installments) AS max_installments,
  SUBSTRING_INDEX(
    GROUP_CONCAT(op.payment_type ORDER BY op.payment_value DESC, op.payment_sequential ASC),
    ',',
    1
  ) AS primary_payment_type
FROM raw_order_payments op
GROUP BY op.order_id;

-- 6. Materialized clean order fact table for fast BI queries & Power BI import
DROP TABLE IF EXISTS fact_orders_clean;

CREATE TABLE fact_orders_clean (
  order_id CHAR(32) PRIMARY KEY,
  customer_id CHAR(32) NOT NULL,
  customer_unique_id CHAR(32) NOT NULL,
  customer_zip_code_prefix INT,
  customer_city VARCHAR(100),
  customer_state CHAR(2),
  order_status VARCHAR(20) NOT NULL,
  is_delivered TINYINT NOT NULL,
  order_purchase_timestamp DATETIME NOT NULL,
  order_month DATE NOT NULL,
  order_approved_at DATETIME NULL,
  order_delivered_carrier_date DATETIME NULL,
  order_delivered_customer_date DATETIME NULL,
  order_estimated_delivery_date DATETIME NOT NULL,
  has_approval_before_purchase TINYINT NOT NULL,
  has_carrier_before_approval TINYINT NOT NULL,
  has_delivery_before_carrier TINYINT NOT NULL,
  has_timeline_anomaly TINYINT NOT NULL,
  delivery_days DECIMAL(8,2) NULL,
  estimated_vs_actual_days INT NULL,
  is_late_delivery TINYINT NULL,
  item_count INT NOT NULL,
  distinct_product_count INT NOT NULL,
  distinct_seller_count INT NOT NULL,
  items_revenue DECIMAL(12,2) NOT NULL,
  freight_revenue DECIMAL(12,2) NOT NULL,
  gross_order_value DECIMAL(12,2) NOT NULL,
  has_items TINYINT NOT NULL,
  total_payment_value DECIMAL(12,2) NOT NULL,
  payment_count INT NOT NULL,
  max_installments INT NOT NULL,
  primary_payment_type VARCHAR(30) NULL,
  has_payment TINYINT NOT NULL,
  KEY idx_foc_customer_unique (customer_unique_id),
  KEY idx_foc_status_month (is_delivered, order_month),
  KEY idx_foc_state (customer_state),
  KEY idx_foc_purchase_ts (order_purchase_timestamp)
);

INSERT INTO fact_orders_clean
SELECT
  co.order_id,
  co.customer_id,
  c.customer_unique_id,
  c.customer_zip_code_prefix,
  c.customer_city,
  c.customer_state,
  co.order_status,
  co.is_delivered,
  co.order_purchase_timestamp,
  STR_TO_DATE(co.order_month, '%Y-%m-%d') AS order_month,
  co.order_approved_at,
  co.order_delivered_carrier_date,
  co.order_delivered_customer_date,
  co.order_estimated_delivery_date,
  co.has_approval_before_purchase,
  co.has_carrier_before_approval,
  co.has_delivery_before_carrier,
  CASE
    WHEN co.has_approval_before_purchase = 1
      OR co.has_carrier_before_approval = 1
      OR co.has_delivery_before_carrier = 1
    THEN 1 ELSE 0
  END AS has_timeline_anomaly,
  co.delivery_days,
  co.estimated_vs_actual_days,
  co.is_late_delivery,
  COALESCE(ois.item_count, 0) AS item_count,
  COALESCE(ois.distinct_product_count, 0) AS distinct_product_count,
  COALESCE(ois.distinct_seller_count, 0) AS distinct_seller_count,
  COALESCE(ois.items_revenue, 0.00) AS items_revenue,
  COALESCE(ois.freight_revenue, 0.00) AS freight_revenue,
  COALESCE(ois.gross_order_value, 0.00) AS gross_order_value,
  CASE WHEN ois.order_id IS NOT NULL THEN 1 ELSE 0 END AS has_items,
  COALESCE(ops.total_payment_value, 0.00) AS total_payment_value,
  COALESCE(ops.payment_count, 0) AS payment_count,
  COALESCE(ops.max_installments, 0) AS max_installments,
  ops.primary_payment_type,
  CASE WHEN ops.order_id IS NOT NULL THEN 1 ELSE 0 END AS has_payment
FROM vw_clean_orders co
INNER JOIN raw_customers c
  ON co.customer_id = c.customer_id
LEFT JOIN vw_order_items_summary ois
  ON co.order_id = ois.order_id
LEFT JOIN vw_order_payments_summary ops
  ON co.order_id = ops.order_id;

-- 7. Data-quality & reconciliation checks on modeled layer
SELECT
  COUNT(*) AS total_orders,
  SUM(is_delivered) AS delivered_orders,
  SUM(CASE WHEN has_items = 0 THEN 1 ELSE 0 END) AS orders_without_items,
  SUM(CASE WHEN has_payment = 0 THEN 1 ELSE 0 END) AS orders_without_payment,
  SUM(has_approval_before_purchase) AS approval_before_purchase_cnt,
  SUM(has_carrier_before_approval) AS carrier_before_approval_cnt,
  SUM(has_delivery_before_carrier) AS delivery_before_carrier_cnt,
  ROUND(SUM(items_revenue), 2) AS total_items_revenue,
  ROUND(SUM(freight_revenue), 2) AS total_freight_revenue,
  ROUND(SUM(gross_order_value), 2) AS total_gross_order_value,
  ROUND(SUM(total_payment_value), 2) AS total_payment_value
FROM fact_orders_clean;

SELECT
  category_translation_status,
  COUNT(*) AS product_count,
  COUNT(DISTINCT product_category_pt) AS distinct_pt_categories
FROM vw_clean_products
GROUP BY category_translation_status
ORDER BY product_count DESC;
