# E-Commerce Business Intelligence & Customer Retention Hub (Olist)

End-to-end business intelligence and customer analytics project on the Brazilian Olist E-Commerce dataset using **Python (Pandas)**, **MySQL 8.0**, and **Power BI**.

## Project Architecture

```text
data/raw/*.csv
   ├──► notebook/01_data_profile.ipynb          # Orders profiling & timestamp validation
   ├──► notebook/02_core_table_profile.ipynb    # Core table profiling & FK integrity checks
   ├──► notebook/03_sales_and_rfm_analysis.ipynb# Timeline audit, KPIs, cohorts, RFM & CSV exports
   │        └──► data/processed/*.csv           # Power BI-ready clean fact, dim & mart tables
   │                 └──► src/generate_report_charts.py # Executive PNG charts -> reports/figures/
   └──► sql/
            ├── 01_create_raw_schema.sql        # MySQL raw_* schema
            ├── 02_load_raw_data.sql            # LOAD DATA LOCAL INFILE with NULLIF & LF/CRLF handling
            ├── 03_clean_and_model.sql          # Clean views & indexed fact_orders_clean table
            ├── 04_sales_product_analysis.sql   # Sales, category, geography, payment & SLA queries
            └── 05_customer_rfm_analysis.sql    # Repeat rate, cohorts & mart_customer_rfm table
```

## Reports & Portfolio Docs

- **Executive BI Report & Recommendations:** [reports/business_insights_report.md](reports/business_insights_report.md)
- **Power BI Data Model & DAX Guide:** [docs/powerbi_model_and_dax.md](docs/powerbi_model_and_dax.md)
- **LinkedIn Portfolio Post Draft:** [docs/linkedin_post_draft.md](docs/linkedin_post_draft.md)

## Key Data Quality Findings & Modeling Rules

- **Order grain & status scope:** `99,441` unique `order_id` records across `8` statuses (`96,478` delivered = `97.02%`). Realized sales KPIs filter to `order_status = 'delivered'`, while all statuses are reconciled separately.
- **No `order_items` × `order_payments` fan-out:** `775` non-delivered/edge orders have no items and `1` order has no payment row. Items and payments are aggregated to `order_id` grain independently before joining into `fact_orders_clean`.
- **Timeline sequence exceptions:** `1,359` orders record `order_delivered_carrier_date < order_approved_at` and `23` record `order_delivered_customer_date < order_delivered_carrier_date`, while `0` orders have delivery before purchase. These rows are retained and flagged (`has_timeline_anomaly`) rather than dropped.
- **Product category translations:** `610` products have missing category names (labeled `'uncategorized'`) and `13` products belong to two untranslated Portuguese categories (`pc_gamer`, `portateis_cozinha_e_preparadores_de_alimentos`), preserved via fallback so no revenue is dropped.
- **Customer identity grain:** Repeat-purchase and RFM analysis group by `customer_unique_id` (`93,358` unique delivered customers), not order-scoped `customer_id`.

## Verified Findings (Delivered Orders)

- **Gross Merchandise Value (GMV):** `R$ 15,419,773.75` (`R$ 13,221,498.11` product revenue + `R$ 2,198,275.64` freight = `14.26%` freight share) across `96,478` orders and `110,197` units.
- **Average Order Value (GMV):** `R$ 159.83` (`R$ 137.04` product-only; `1.14` items/order).
- **Peak month:** November 2017 (`7,289` delivered orders, `R$ 1,153,364.20` GMV, `+53.55%` MoM).
- **Top categories (Product Revenue):** `health_beauty` (`R$ 1.23M`, `9.33%`), `watches_gifts` (`R$ 1.17M`, `8.82%`), `bed_bath_table` (`R$ 1.02M`, `7.74%`). Top 15 categories drive `76.34%` of product revenue.
- **Geography & logistics:** `SP` leads with `37.42%` of GMV (`R$ 5.77M`, `8.76` avg delivery days, `4.49%` late), followed by `RJ` (`13.33%`, `15.31` days, `12.11%` late) and `MG` (`11.80%`). Overall average delivery is `12.56` days (`6.77%` late).
- **Payments:** Credit cards account for `78.46%` of payment value (`3.50` avg installments), followed by `boleto` (`17.96%`), `voucher` (`2.22%`), and `debit_card` (`1.35%`).
- **Retention & RFM:** Only `3.00%` (`2,801` of `93,358`) of delivered customers placed `2+` orders, contributing `5.60%` of GMV (`R$ 291.03` avg LTV for 2-order buyers vs. `R$ 160.73` for 1-time buyers; median repeat gap `29` days). `Recent High-Value` (`15.44%` of customers) drives `28.23%` of GMV, while `Champions` (`1.05%` of customers) average `R$ 372.85` LTV.

## How to Reproduce

1. **Python pipeline:** Place the Olist CSVs in `data/raw/`, run `notebook/01_data_profile.ipynb`, `02_core_table_profile.ipynb`, and `03_sales_and_rfm_analysis.ipynb` to generate Power BI-ready exports in `data/processed/`, then run `python src/generate_report_charts.py` to refresh `reports/figures/`.
2. **MySQL 8.0 pipeline:** Run `sql/01_create_raw_schema.sql` through `sql/05_customer_rfm_analysis.sql` in order (with `--local-infile=1` enabled for `02_load_raw_data.sql`).
3. **Power BI:** Connect to `data/processed/` (or the MySQL tables `fact_orders_clean` and `mart_customer_rfm`) using the model and DAX measures in [docs/powerbi_model_and_dax.md](docs/powerbi_model_and_dax.md).
