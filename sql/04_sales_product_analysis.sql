-- Day 3: Sales, Revenue, Product Category, Geography, Payment, and Delivery Analysis.
-- Prerequisites: Run sql/01_create_raw_schema.sql, 02_load_raw_data.sql, and 03_clean_and_model.sql.
--
-- Scope rule:
--   Realized sales KPIs use delivered orders (is_delivered = 1) to avoid counting
--   canceled/unavailable orders as revenue. An order-status table is included for
--   full reconciliation across all 99,441 orders.

USE ecommerce_intelligence;

-- 1. Executive Headline KPIs (Delivered Orders)
SELECT
  COUNT(*) AS delivered_orders,
  COUNT(DISTINCT customer_unique_id) AS unique_delivered_customers,
  SUM(item_count) AS total_units_sold,
  ROUND(SUM(items_revenue), 2) AS product_revenue,
  ROUND(SUM(freight_revenue), 2) AS freight_revenue,
  ROUND(SUM(gross_order_value), 2) AS gross_merchandise_value,
  ROUND(SUM(total_payment_value), 2) AS total_payment_collected,
  ROUND(AVG(gross_order_value), 2) AS avg_order_value_gmv,
  ROUND(AVG(items_revenue), 2) AS avg_order_value_product_only,
  ROUND(AVG(item_count), 2) AS avg_items_per_order,
  ROUND(SUM(freight_revenue) / NULLIF(SUM(gross_order_value), 0) * 100, 2) AS freight_share_pct,
  ROUND(AVG(delivery_days), 2) AS avg_delivery_days,
  ROUND(AVG(CASE WHEN is_late_delivery IS NOT NULL THEN is_late_delivery END) * 100, 2) AS late_delivery_pct
FROM fact_orders_clean
WHERE is_delivered = 1;

-- 2. Order Status Reconciliation (All 99,441 Orders)
SELECT
  order_status,
  COUNT(*) AS order_count,
  ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_of_orders,
  SUM(CASE WHEN has_items = 0 THEN 1 ELSE 0 END) AS orders_without_items,
  ROUND(SUM(items_revenue), 2) AS items_revenue,
  ROUND(SUM(freight_revenue), 2) AS freight_revenue,
  ROUND(SUM(gross_order_value), 2) AS gross_order_value,
  ROUND(SUM(total_payment_value), 2) AS total_payment_value
FROM fact_orders_clean
GROUP BY order_status
ORDER BY order_count DESC;

-- 3. Monthly Sales Trend & Month-over-Month Growth (Delivered Orders)
--    Note: 2016-09 (first partial month) and 2018-09/2018-10 (0 delivered orders)
--    reflect dataset collection boundaries.
WITH monthly_sales AS (
  SELECT
    order_month,
    COUNT(*) AS delivered_orders,
    COUNT(DISTINCT customer_unique_id) AS unique_customers,
    SUM(item_count) AS units_sold,
    ROUND(SUM(items_revenue), 2) AS product_revenue,
    ROUND(SUM(gross_order_value), 2) AS gmv,
    ROUND(AVG(gross_order_value), 2) AS aov
  FROM fact_orders_clean
  WHERE is_delivered = 1
  GROUP BY order_month
)
SELECT
  order_month,
  delivered_orders,
  unique_customers,
  units_sold,
  product_revenue,
  gmv,
  aov,
  LAG(gmv) OVER (ORDER BY order_month) AS prev_month_gmv,
  ROUND(
    (gmv - LAG(gmv) OVER (ORDER BY order_month))
    / NULLIF(LAG(gmv) OVER (ORDER BY order_month), 0) * 100,
    2
  ) AS mom_gmv_growth_pct
FROM monthly_sales
ORDER BY order_month;

-- 4. Product Category Performance (Top 20 by Product Revenue, Delivered Orders)
WITH category_sales AS (
  SELECT
    oie.product_category_clean AS category,
    oie.category_translation_status,
    COUNT(DISTINCT oie.order_id) AS orders_with_category,
    COUNT(*) AS units_sold,
    ROUND(SUM(oie.item_price), 2) AS product_revenue,
    ROUND(SUM(oie.freight_value), 2) AS freight_revenue,
    ROUND(SUM(oie.gross_item_value), 2) AS total_gmv,
    ROUND(AVG(oie.item_price), 2) AS avg_item_price,
    ROUND(AVG(oie.freight_value), 2) AS avg_freight_per_unit
  FROM vw_order_items_enriched oie
  INNER JOIN fact_orders_clean foc
    ON oie.order_id = foc.order_id
  WHERE foc.is_delivered = 1
  GROUP BY oie.product_category_clean, oie.category_translation_status
)
SELECT
  category,
  category_translation_status,
  orders_with_category,
  units_sold,
  product_revenue,
  ROUND(product_revenue * 100.0 / SUM(product_revenue) OVER (), 2) AS revenue_share_pct,
  ROUND(
    SUM(product_revenue) OVER (ORDER BY product_revenue DESC)
    * 100.0 / SUM(product_revenue) OVER (),
    2
  ) AS cumulative_revenue_pct,
  freight_revenue,
  total_gmv,
  avg_item_price,
  avg_freight_per_unit
FROM category_sales
ORDER BY product_revenue DESC
LIMIT 20;

-- 5. Bottom 10 Product Categories (Delivered Orders, min 10 units to exclude one-offs)
SELECT
  oie.product_category_clean AS category,
  oie.category_translation_status,
  COUNT(DISTINCT oie.order_id) AS orders_with_category,
  COUNT(*) AS units_sold,
  ROUND(SUM(oie.item_price), 2) AS product_revenue,
  ROUND(AVG(oie.item_price), 2) AS avg_item_price
FROM vw_order_items_enriched oie
INNER JOIN fact_orders_clean foc
  ON oie.order_id = foc.order_id
WHERE foc.is_delivered = 1
GROUP BY oie.product_category_clean, oie.category_translation_status
HAVING COUNT(*) >= 10
ORDER BY product_revenue ASC
LIMIT 10;

-- 6. State-Level Revenue, Freight Burden, and Delivery Performance (Delivered Orders)
SELECT
  customer_state,
  COUNT(*) AS delivered_orders,
  COUNT(DISTINCT customer_unique_id) AS unique_customers,
  ROUND(SUM(items_revenue), 2) AS product_revenue,
  ROUND(SUM(freight_revenue), 2) AS freight_revenue,
  ROUND(SUM(gross_order_value), 2) AS gmv,
  ROUND(SUM(gross_order_value) * 100.0 / SUM(SUM(gross_order_value)) OVER (), 2) AS gmv_share_pct,
  ROUND(AVG(gross_order_value), 2) AS aov,
  ROUND(SUM(freight_revenue) / NULLIF(SUM(gross_order_value), 0) * 100, 2) AS freight_share_pct,
  ROUND(AVG(delivery_days), 2) AS avg_delivery_days,
  ROUND(AVG(CASE WHEN is_late_delivery IS NOT NULL THEN is_late_delivery END) * 100, 2) AS late_delivery_pct
FROM fact_orders_clean
WHERE is_delivered = 1
GROUP BY customer_state
ORDER BY gmv DESC;

-- 7. Payment Method Mix & Installment Behavior (Delivered Orders)
SELECT
  op.payment_type,
  COUNT(*) AS payment_rows,
  COUNT(DISTINCT op.order_id) AS order_count,
  ROUND(SUM(op.payment_value), 2) AS total_payment_value,
  ROUND(SUM(op.payment_value) * 100.0 / SUM(SUM(op.payment_value)) OVER (), 2) AS payment_share_pct,
  ROUND(AVG(op.payment_value), 2) AS avg_payment_value,
  ROUND(AVG(op.payment_installments), 2) AS avg_installments,
  MAX(op.payment_installments) AS max_installments
FROM raw_order_payments op
INNER JOIN fact_orders_clean foc
  ON op.order_id = foc.order_id
WHERE foc.is_delivered = 1
GROUP BY op.payment_type
ORDER BY total_payment_value DESC;

-- 8. Delivery Timeline Anomaly Sensitivity Check (Delivered Orders)
--    Verifies whether the 1,359 carrier-before-approval and 23 delivery-before-carrier
--    records materially skew overall delivery duration or late-delivery KPIs.
SELECT
  has_timeline_anomaly,
  COUNT(*) AS delivered_orders,
  ROUND(AVG(delivery_days), 2) AS avg_delivery_days,
  ROUND(AVG(estimated_vs_actual_days), 2) AS avg_days_early_or_late,
  ROUND(AVG(CASE WHEN is_late_delivery IS NOT NULL THEN is_late_delivery END) * 100, 2) AS late_delivery_pct
FROM fact_orders_clean
WHERE is_delivered = 1
GROUP BY has_timeline_anomaly
ORDER BY has_timeline_anomaly;
