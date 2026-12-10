-- Task 4b: Load the six core Olist CSV files into the raw MySQL tables.
-- Prerequisites:
--   1. Run sql/01_create_raw_schema.sql first.
--   2. Enable local_infile on the MySQL server and client:
--        SET GLOBAL local_infile = 1;
--        mysql --local-infile=1 -u root -p < sql/02_load_raw_data.sql
--
-- Note on line endings verified from the raw CSVs:
--   - olist_*.csv use LF ('\n')
--   - product_category_name_translation.csv uses CRLF ('\r\n')

USE ecommerce_intelligence;

SET FOREIGN_KEY_CHECKS = 0;

TRUNCATE TABLE raw_category_translation;
TRUNCATE TABLE raw_order_payments;
TRUNCATE TABLE raw_order_items;
TRUNCATE TABLE raw_products;
TRUNCATE TABLE raw_orders;
TRUNCATE TABLE raw_customers;

SET FOREIGN_KEY_CHECKS = 1;

LOAD DATA LOCAL INFILE 'F:/data science/ecommerce-intelligence-hub/data/raw/olist_customers_dataset.csv'
INTO TABLE raw_customers
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(
  customer_id,
  customer_unique_id,
  @customer_zip_code_prefix,
  @customer_city,
  @customer_state
)
SET
  customer_zip_code_prefix = NULLIF(TRIM(@customer_zip_code_prefix), ''),
  customer_city            = NULLIF(TRIM(@customer_city), ''),
  customer_state           = NULLIF(TRIM(@customer_state), '');

LOAD DATA LOCAL INFILE 'F:/data science/ecommerce-intelligence-hub/data/raw/olist_orders_dataset.csv'
INTO TABLE raw_orders
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(
  order_id,
  customer_id,
  order_status,
  order_purchase_timestamp,
  @order_approved_at,
  @order_delivered_carrier_date,
  @order_delivered_customer_date,
  order_estimated_delivery_date
)
SET
  order_approved_at             = NULLIF(TRIM(@order_approved_at), ''),
  order_delivered_carrier_date  = NULLIF(TRIM(@order_delivered_carrier_date), ''),
  order_delivered_customer_date = NULLIF(TRIM(@order_delivered_customer_date), '');

LOAD DATA LOCAL INFILE 'F:/data science/ecommerce-intelligence-hub/data/raw/olist_products_dataset.csv'
INTO TABLE raw_products
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(
  product_id,
  @product_category_name,
  @product_name_lenght,
  @product_description_lenght,
  @product_photos_qty,
  @product_weight_g,
  @product_length_cm,
  @product_height_cm,
  @product_width_cm
)
SET
  product_category_name      = NULLIF(TRIM(@product_category_name), ''),
  product_name_lenght        = NULLIF(TRIM(@product_name_lenght), ''),
  product_description_lenght = NULLIF(TRIM(@product_description_lenght), ''),
  product_photos_qty         = NULLIF(TRIM(@product_photos_qty), ''),
  product_weight_g           = NULLIF(TRIM(@product_weight_g), ''),
  product_length_cm          = NULLIF(TRIM(@product_length_cm), ''),
  product_height_cm          = NULLIF(TRIM(@product_height_cm), ''),
  product_width_cm           = NULLIF(TRIM(@product_width_cm), '');

LOAD DATA LOCAL INFILE 'F:/data science/ecommerce-intelligence-hub/data/raw/olist_order_items_dataset.csv'
INTO TABLE raw_order_items
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(
  order_id,
  order_item_id,
  product_id,
  seller_id,
  shipping_limit_date,
  price,
  freight_value
);

LOAD DATA LOCAL INFILE 'F:/data science/ecommerce-intelligence-hub/data/raw/olist_order_payments_dataset.csv'
INTO TABLE raw_order_payments
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(
  order_id,
  payment_sequential,
  payment_type,
  payment_installments,
  payment_value
);

LOAD DATA LOCAL INFILE 'F:/data science/ecommerce-intelligence-hub/data/raw/product_category_name_translation.csv'
INTO TABLE raw_category_translation
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(
  product_category_name,
  product_category_name_english
);

-- Post-load row count reconciliation against Task 1 & Task 3 CSV profiles
SELECT 'raw_customers' AS table_name, COUNT(*) AS loaded_rows, 99441 AS expected_rows FROM raw_customers
UNION ALL
SELECT 'raw_orders', COUNT(*), 99441 FROM raw_orders
UNION ALL
SELECT 'raw_products', COUNT(*), 32951 FROM raw_products
UNION ALL
SELECT 'raw_order_items', COUNT(*), 112650 FROM raw_order_items
UNION ALL
SELECT 'raw_order_payments', COUNT(*), 103886 FROM raw_order_payments
UNION ALL
SELECT 'raw_category_translation', COUNT(*), 71 FROM raw_category_translation;
