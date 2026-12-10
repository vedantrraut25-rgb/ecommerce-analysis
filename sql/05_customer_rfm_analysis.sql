-- Day 4: Customer Retention, Repeat Purchase Behavior, Cohort Analysis, and RFM Segmentation.
-- Prerequisites: Run sql/01_create_raw_schema.sql, 02_load_raw_data.sql, and 03_clean_and_model.sql.
--
-- Customer grain rule:
--   Always group by customer_unique_id (not customer_id, which is order-scoped in Olist)
--   on delivered orders (is_delivered = 1).

USE ecommerce_intelligence;

-- 1. Customer Repeat-Purchase Summary & Revenue Contribution
WITH customer_orders AS (
  SELECT
    customer_unique_id,
    COUNT(*) AS order_count,
    ROUND(SUM(gross_order_value), 2) AS total_gmv,
    ROUND(SUM(items_revenue), 2) AS total_product_revenue
  FROM fact_orders_clean
  WHERE is_delivered = 1
  GROUP BY customer_unique_id
)
SELECT
  COUNT(*) AS unique_customers,
  SUM(CASE WHEN order_count = 1 THEN 1 ELSE 0 END) AS one_time_customers,
  SUM(CASE WHEN order_count >= 2 THEN 1 ELSE 0 END) AS repeat_customers,
  ROUND(SUM(CASE WHEN order_count >= 2 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS repeat_rate_pct,
  ROUND(SUM(CASE WHEN order_count = 1 THEN total_gmv ELSE 0 END), 2) AS one_time_gmv,
  ROUND(SUM(CASE WHEN order_count >= 2 THEN total_gmv ELSE 0 END), 2) AS repeat_gmv,
  ROUND(
    SUM(CASE WHEN order_count >= 2 THEN total_gmv ELSE 0 END)
    * 100.0 / NULLIF(SUM(total_gmv), 0),
    2
  ) AS repeat_gmv_share_pct,
  ROUND(AVG(CASE WHEN order_count = 1 THEN total_gmv END), 2) AS avg_ltv_one_time,
  ROUND(AVG(CASE WHEN order_count >= 2 THEN total_gmv END), 2) AS avg_ltv_repeat
FROM customer_orders;

-- 2. Order Frequency Distribution (1, 2, 3, 4+ Orders)
WITH customer_orders AS (
  SELECT
    customer_unique_id,
    COUNT(*) AS order_count,
    SUM(gross_order_value) AS total_gmv
  FROM fact_orders_clean
  WHERE is_delivered = 1
  GROUP BY customer_unique_id
)
SELECT
  CASE
    WHEN order_count >= 4 THEN '4+ orders'
    ELSE CONCAT(order_count, IF(order_count = 1, ' order', ' orders'))
  END AS frequency_bucket,
  COUNT(*) AS customer_count,
  ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS customer_share_pct,
  SUM(order_count) AS total_orders,
  ROUND(SUM(total_gmv), 2) AS total_gmv,
  ROUND(SUM(total_gmv) * 100.0 / SUM(SUM(total_gmv)) OVER (), 2) AS gmv_share_pct,
  ROUND(AVG(total_gmv), 2) AS avg_customer_ltv
FROM customer_orders
GROUP BY
  CASE
    WHEN order_count >= 4 THEN '4+ orders'
    ELSE CONCAT(order_count, IF(order_count = 1, ' order', ' orders'))
  END
ORDER BY MIN(order_count);

-- 3. Time Between First and Second Purchase (Repeat Customers)
WITH ranked_orders AS (
  SELECT
    customer_unique_id,
    order_id,
    order_purchase_timestamp,
    ROW_NUMBER() OVER (
      PARTITION BY customer_unique_id
      ORDER BY order_purchase_timestamp, order_id
    ) AS purchase_seq
  FROM fact_orders_clean
  WHERE is_delivered = 1
),
first_second AS (
  SELECT
    o1.customer_unique_id,
    o1.order_purchase_timestamp AS first_order_ts,
    o2.order_purchase_timestamp AS second_order_ts,
    DATEDIFF(DATE(o2.order_purchase_timestamp), DATE(o1.order_purchase_timestamp)) AS days_to_repeat
  FROM ranked_orders o1
  INNER JOIN ranked_orders o2
    ON o1.customer_unique_id = o2.customer_unique_id
   AND o1.purchase_seq = 1
   AND o2.purchase_seq = 2
)
SELECT
  CASE
    WHEN days_to_repeat = 0 THEN '0 days (same day)'
    WHEN days_to_repeat BETWEEN 1 AND 7 THEN '1-7 days'
    WHEN days_to_repeat BETWEEN 8 AND 30 THEN '8-30 days'
    WHEN days_to_repeat BETWEEN 31 AND 90 THEN '31-90 days'
    WHEN days_to_repeat BETWEEN 91 AND 180 THEN '91-180 days'
    ELSE '181+ days'
  END AS repeat_window,
  COUNT(*) AS repeat_customers,
  ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS share_pct,
  ROUND(AVG(days_to_repeat), 1) AS avg_days_in_bucket
FROM first_second
GROUP BY
  CASE
    WHEN days_to_repeat = 0 THEN '0 days (same day)'
    WHEN days_to_repeat BETWEEN 1 AND 7 THEN '1-7 days'
    WHEN days_to_repeat BETWEEN 8 AND 30 THEN '8-30 days'
    WHEN days_to_repeat BETWEEN 31 AND 90 THEN '31-90 days'
    WHEN days_to_repeat BETWEEN 91 AND 180 THEN '91-180 days'
    ELSE '181+ days'
  END
ORDER BY MIN(days_to_repeat);

-- 4. Repeat Purchase Rate by First-Order Product Category (Top 15 Acquisition Categories)
WITH first_order AS (
  SELECT
    customer_unique_id,
    order_id,
    ROW_NUMBER() OVER (
      PARTITION BY customer_unique_id
      ORDER BY order_purchase_timestamp, order_id
    ) AS purchase_seq
  FROM fact_orders_clean
  WHERE is_delivered = 1
),
customer_order_counts AS (
  SELECT
    customer_unique_id,
    COUNT(*) AS total_orders
  FROM fact_orders_clean
  WHERE is_delivered = 1
  GROUP BY customer_unique_id
),
first_category AS (
  SELECT
    fo.customer_unique_id,
    SUBSTRING_INDEX(
      GROUP_CONCAT(oie.product_category_clean ORDER BY oie.item_price DESC, oie.order_item_id ASC),
      ',',
      1
    ) AS entry_category
  FROM first_order fo
  INNER JOIN vw_order_items_enriched oie
    ON fo.order_id = oie.order_id
  WHERE fo.purchase_seq = 1
  GROUP BY fo.customer_unique_id
)
SELECT
  fc.entry_category,
  COUNT(*) AS acquired_customers,
  SUM(CASE WHEN coc.total_orders >= 2 THEN 1 ELSE 0 END) AS repeat_customers,
  ROUND(SUM(CASE WHEN coc.total_orders >= 2 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS repeat_rate_pct
FROM first_category fc
INNER JOIN customer_order_counts coc
  ON fc.customer_unique_id = coc.customer_unique_id
GROUP BY fc.entry_category
HAVING COUNT(*) >= 500
ORDER BY repeat_rate_pct DESC, acquired_customers DESC
LIMIT 15;

-- 5. Monthly Cohort Retention Matrix (Months 0 to 12)
WITH customer_cohort AS (
  SELECT
    customer_unique_id,
    MIN(order_month) AS cohort_month
  FROM fact_orders_clean
  WHERE is_delivered = 1
  GROUP BY customer_unique_id
),
cohort_activity AS (
  SELECT
    cc.cohort_month,
    TIMESTAMPDIFF(MONTH, cc.cohort_month, foc.order_month) AS cohort_index,
    COUNT(DISTINCT foc.customer_unique_id) AS active_customers
  FROM customer_cohort cc
  INNER JOIN fact_orders_clean foc
    ON cc.customer_unique_id = foc.customer_unique_id
   AND foc.is_delivered = 1
  GROUP BY cc.cohort_month, TIMESTAMPDIFF(MONTH, cc.cohort_month, foc.order_month)
),
cohort_sizes AS (
  SELECT
    cohort_month,
    active_customers AS cohort_size
  FROM cohort_activity
  WHERE cohort_index = 0
)
SELECT
  ca.cohort_month,
  cs.cohort_size,
  ca.cohort_index,
  ca.active_customers,
  ROUND(ca.active_customers * 100.0 / cs.cohort_size, 2) AS retention_pct
FROM cohort_activity ca
INNER JOIN cohort_sizes cs
  ON ca.cohort_month = cs.cohort_month
WHERE ca.cohort_index BETWEEN 0 AND 12
ORDER BY ca.cohort_month, ca.cohort_index;

-- 6. Materialized RFM Customer Segmentation Table (Power BI-ready)
--    Snapshot date = 1 day after the latest delivered order purchase timestamp.
--    Frequency scoring note: ~97% of Olist customers place exactly 1 order, so
--    applying NTILE(5) to Frequency would split identical 1-order customers across
--    arbitrary buckets. Instead, Frequency uses explicit order-count tiers (1 / 3 / 4 / 5),
--    while Recency and Monetary use NTILE(5).
DROP TABLE IF EXISTS mart_customer_rfm;

CREATE TABLE mart_customer_rfm (
  customer_unique_id CHAR(32) PRIMARY KEY,
  customer_state CHAR(2),
  first_order_date DATE NOT NULL,
  last_order_date DATE NOT NULL,
  snapshot_date DATE NOT NULL,
  recency_days INT NOT NULL,
  frequency INT NOT NULL,
  monetary_gmv DECIMAL(12,2) NOT NULL,
  monetary_items DECIMAL(12,2) NOT NULL,
  avg_order_value DECIMAL(12,2) NOT NULL,
  r_score TINYINT NOT NULL,
  f_score TINYINT NOT NULL,
  m_score TINYINT NOT NULL,
  rfm_code CHAR(3) NOT NULL,
  rfm_segment VARCHAR(30) NOT NULL,
  KEY idx_rfm_segment (rfm_segment),
  KEY idx_rfm_state (customer_state)
);

INSERT INTO mart_customer_rfm
WITH snapshot_ref AS (
  SELECT DATE_ADD(DATE(MAX(order_purchase_timestamp)), INTERVAL 1 DAY) AS snapshot_date
  FROM fact_orders_clean
  WHERE is_delivered = 1
),
customer_metrics AS (
  SELECT
    foc.customer_unique_id,
    SUBSTRING_INDEX(
      GROUP_CONCAT(foc.customer_state ORDER BY foc.order_purchase_timestamp DESC, foc.order_id DESC),
      ',',
      1
    ) AS customer_state,
    DATE(MIN(foc.order_purchase_timestamp)) AS first_order_date,
    DATE(MAX(foc.order_purchase_timestamp)) AS last_order_date,
    sr.snapshot_date,
    DATEDIFF(sr.snapshot_date, DATE(MAX(foc.order_purchase_timestamp))) AS recency_days,
    COUNT(*) AS frequency,
    ROUND(SUM(foc.gross_order_value), 2) AS monetary_gmv,
    ROUND(SUM(foc.items_revenue), 2) AS monetary_items,
    ROUND(AVG(foc.gross_order_value), 2) AS avg_order_value
  FROM fact_orders_clean foc
  CROSS JOIN snapshot_ref sr
  WHERE foc.is_delivered = 1
  GROUP BY foc.customer_unique_id, sr.snapshot_date
),
scored AS (
  SELECT
    cm.*,
    NTILE(5) OVER (ORDER BY cm.recency_days DESC) AS r_score,
    CASE
      WHEN cm.frequency = 1 THEN 1
      WHEN cm.frequency = 2 THEN 3
      WHEN cm.frequency = 3 THEN 4
      ELSE 5
    END AS f_score,
    NTILE(5) OVER (ORDER BY cm.monetary_gmv ASC) AS m_score
  FROM customer_metrics cm
)
SELECT
  s.customer_unique_id,
  s.customer_state,
  s.first_order_date,
  s.last_order_date,
  s.snapshot_date,
  s.recency_days,
  s.frequency,
  s.monetary_gmv,
  s.monetary_items,
  s.avg_order_value,
  s.r_score,
  s.f_score,
  s.m_score,
  CONCAT(s.r_score, s.f_score, s.m_score) AS rfm_code,
  CASE
    WHEN s.f_score >= 3 AND s.r_score >= 4 AND s.m_score >= 4 THEN 'Champions'
    WHEN s.f_score >= 3 AND s.r_score >= 3 THEN 'Loyal Customers'
    WHEN s.f_score >= 3 AND s.r_score <= 2 THEN 'At-Risk Repeaters'
    WHEN s.f_score = 1 AND s.r_score >= 4 AND s.m_score >= 4 THEN 'Recent High-Value'
    WHEN s.f_score = 1 AND s.r_score >= 4 THEN 'Recent Customers'
    WHEN s.f_score = 1 AND s.r_score = 3 AND s.m_score >= 3 THEN 'Promising'
    WHEN s.f_score = 1 AND s.r_score = 2 THEN 'Need Attention'
    ELSE 'Hibernating'
  END AS rfm_segment
FROM scored s;

-- 7. RFM Segment Summary (Size, Revenue Share, and Behavioral Averages)
SELECT
  rfm_segment,
  COUNT(*) AS customers,
  ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS customer_share_pct,
  ROUND(SUM(monetary_gmv), 2) AS total_gmv,
  ROUND(SUM(monetary_gmv) * 100.0 / SUM(SUM(monetary_gmv)) OVER (), 2) AS gmv_share_pct,
  ROUND(AVG(recency_days), 1) AS avg_recency_days,
  ROUND(AVG(frequency), 2) AS avg_frequency,
  ROUND(AVG(monetary_gmv), 2) AS avg_monetary_gmv,
  ROUND(AVG(avg_order_value), 2) AS avg_aov
FROM mart_customer_rfm
GROUP BY rfm_segment
ORDER BY total_gmv DESC;
