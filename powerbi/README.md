# Power BI Workbook Folder

Save your `.pbix` report here (e.g., `olist_ecommerce_bi.pbix`).

## Quick Build Checklist

1. Open **Power BI Desktop** $\rightarrow$ **Get Data** $\rightarrow$ **Text/CSV** and import the files from `../data/processed/`:
   - `fact_orders_clean.csv`
   - `fact_order_items_enriched.csv`
   - `dim_products_clean.csv`
   - `mart_customer_rfm.csv`
   - `mart_cohort_retention.csv`
   - `mart_monthly_sales.csv` (optional QA reference)
2. Create `dim_date`, relationships, and DAX measures from [../docs/powerbi_model_and_dax.md](../docs/powerbi_model_and_dax.md).
3. Verify unfiltered card totals against the reconciliation targets in `docs/powerbi_model_and_dax.md` (`96,478` delivered orders, `R$ 15,419,773.75` GMV, `3.00%` repeat rate).
4. Export dashboard page screenshots to `../reports/figures/` for portfolio presentation.
