# Power BI Data Model, DAX Measures & Dashboard Blueprint

This guide maps the processed CSVs in `data/processed/` (exported by `notebook/03_sales_and_rfm_analysis.ipynb`) into a clean Power BI star schema and provides verified reconciliation targets.

---

## 1. Tables to Import (`data/processed/`)

| File | Role | Grain | Rows |
|---|---|---|---:|
| `fact_orders_clean.csv` | Core order fact | 1 row per `order_id` | 99,441 |
| `fact_order_items_enriched.csv` | Line-item fact | 1 row per `(order_id, order_item_id)` | 112,650 |
| `dim_products_clean.csv` | Product dimension | 1 row per `product_id` | 32,951 |
| `mart_customer_rfm.csv` | Customer RFM & dimension | 1 row per delivered `customer_unique_id` | 93,358 |
| `mart_monthly_sales.csv` | Monthly summary (optional/QA) | 1 row per `order_month` | 23 |
| `mart_cohort_retention.csv` | Pre-aggregated cohort matrix | 1 row per `(cohort_month, cohort_index)` | 188 |

> **Why `order_payments` is already rolled up into `fact_orders_clean`:** Joining `order_items` and `order_payments` directly in Power BI creates a many-to-many fan-out on multi-item / split-payment orders. Pre-aggregating payments into `fact_orders_clean` avoids inflated revenue totals.

---

## 2. Recommended Date Table (Calculated Table DAX)

Create a dedicated `dim_date` table and mark it as the Date Table (`Date`):

```dax
dim_date =
ADDCOLUMNS (
    CALENDAR ( DATE ( 2016, 9, 1 ), DATE ( 2018, 10, 31 ) ),
    "Year", YEAR ( [Date] ),
    "MonthNumber", MONTH ( [Date] ),
    "YearMonth", FORMAT ( [Date], "YYYY-MM" ),
    "MonthStart", DATE ( YEAR ( [Date] ), MONTH ( [Date] ), 1 ),
    "Quarter", "Q" & FORMAT ( [Date], "Q" ) & " " & YEAR ( [Date] )
)
```

Create a helper date column in `fact_orders_clean` in Power Query (or DAX) extracting the date part of `order_purchase_timestamp` (`order_purchase_date`), then link:

- `dim_date[Date]` (`1`) $\rightarrow$ `fact_orders_clean[order_purchase_date]` (`*`) — **Active**
- `fact_orders_clean[order_id]` (`1`) $\rightarrow$ `fact_order_items_enriched[order_id]` (`*`) — **Single-direction**
- `dim_products_clean[product_id]` (`1`) $\rightarrow$ `fact_order_items_enriched[product_id]` (`*`) — **Single-direction**
- `mart_customer_rfm[customer_unique_id]` (`1`) $\rightarrow$ `fact_orders_clean[customer_unique_id]` (`*`) — **Single-direction**

---

## 3. Core DAX Measures

```dax
// --- Sales & Revenue (Delivered Scope) ---
Delivered Orders =
CALCULATE (
    COUNTROWS ( fact_orders_clean ),
    fact_orders_clean[is_delivered] = 1
)

All Orders =
COUNTROWS ( fact_orders_clean )

Product Revenue =
CALCULATE (
    SUM ( fact_orders_clean[items_revenue] ),
    fact_orders_clean[is_delivered] = 1
)

Freight Revenue =
CALCULATE (
    SUM ( fact_orders_clean[freight_revenue] ),
    fact_orders_clean[is_delivered] = 1
)

Gross Merchandise Value (GMV) =
CALCULATE (
    SUM ( fact_orders_clean[gross_order_value] ),
    fact_orders_clean[is_delivered] = 1
)

Average Order Value (GMV) =
DIVIDE ( [Gross Merchandise Value (GMV)], [Delivered Orders] )

Freight Share % =
DIVIDE ( [Freight Revenue], [Gross Merchandise Value (GMV)] )

Units Sold =
CALCULATE (
    SUM ( fact_orders_clean[item_count] ),
    fact_orders_clean[is_delivered] = 1
)

MoM GMV Growth % =
VAR CurrentGMV = [Gross Merchandise Value (GMV)]
VAR PrevGMV =
    CALCULATE (
        [Gross Merchandise Value (GMV)],
        DATEADD ( dim_date[Date], -1, MONTH )
    )
RETURN
DIVIDE ( CurrentGMV - PrevGMV, PrevGMV )

// --- Delivery SLA ---
Avg Delivery Days =
CALCULATE (
    AVERAGE ( fact_orders_clean[delivery_days] ),
    fact_orders_clean[is_delivered] = 1
)

Late Delivery % =
DIVIDE (
    CALCULATE (
        COUNTROWS ( fact_orders_clean ),
        fact_orders_clean[is_delivered] = 1,
        fact_orders_clean[is_late_delivery] = 1
    ),
    CALCULATE (
        COUNTROWS ( fact_orders_clean ),
        fact_orders_clean[is_delivered] = 1,
        NOT ISBLANK ( fact_orders_clean[is_late_delivery] )
    )
)

// --- Customer & Retention ---
Unique Delivered Customers =
CALCULATE (
    DISTINCTCOUNT ( fact_orders_clean[customer_unique_id] ),
    fact_orders_clean[is_delivered] = 1
)

Repeat Customers =
CALCULATE (
    COUNTROWS ( mart_customer_rfm ),
    mart_customer_rfm[frequency] >= 2
)

Repeat Purchase Rate % =
DIVIDE ( [Repeat Customers], COUNTROWS ( mart_customer_rfm ) )

RFM Segment GMV =
SUM ( mart_customer_rfm[monetary_gmv] )

// --- Item-Level Measures (required when slicing by dim_products_clean) ---
Item Product Revenue =
CALCULATE (
    SUM ( fact_order_items_enriched[item_price] ),
    fact_orders_clean[is_delivered] = 1
)

Item Freight Revenue =
CALCULATE (
    SUM ( fact_order_items_enriched[freight_value] ),
    fact_orders_clean[is_delivered] = 1
)

Item Units Sold =
CALCULATE (
    COUNTROWS ( fact_order_items_enriched ),
    fact_orders_clean[is_delivered] = 1
)

Category Orders =
CALCULATE (
    DISTINCTCOUNT ( fact_order_items_enriched[order_id] ),
    fact_orders_clean[is_delivered] = 1
)
```

---

## 4. Recommended 4-Page Dashboard Layout

1. **Executive Overview:** KPI cards (`Delivered Orders`, `GMV`, `Product Revenue`, `AOV`, `Unique Customers`, `Late Delivery %`), monthly GMV + order trend line, and order-status reconciliation table.
2. **Product & Category Performance:** Top 15 categories bar chart (`Product Revenue` vs `Units Sold`), Pareto cumulative share, and category average price vs. freight burden scatter.
3. **Logistics & Regional Performance:** Brazil state choropleth/filled map (`GMV` and `Late Delivery %` by `customer_state`), state comparison table (`SP`, `RJ`, `MG`, `BA`, etc.), and payment method breakdown.
4. **Customer Retention & RFM:** Repeat vs. 1-time buyer split (`3.00%` repeat rate), RFM segment treemap/bar chart (`Recent High-Value`, `Hibernating`, `Need Attention`, `Champions`, etc.), and `mart_cohort_retention` heatmap (`cohort_month` x `cohort_index`).

---

## 5. Reconciliation Targets (Verified Against `03_sales_and_rfm_analysis.ipynb`)

When validating Power BI cards (with no date/state filters applied), confirm they match these exact totals:

- **All Orders:** `99,441` (`96,478` delivered = `97.02%`)
- **Unique Delivered Customers:** `93,358` (`2,801` repeat = `3.00%`)
- **Units Sold (Delivered):** `110,197`
- **Product Revenue (Delivered):** `R$ 13,221,498.11`
- **Freight Revenue (Delivered):** `R$ 2,198,275.64` (`14.26%` of GMV)
- **Gross Merchandise Value (Delivered):** `R$ 15,419,773.75`
- **Average Order Value (GMV):** `R$ 159.83`
- **Average Delivery Days:** `12.56` days (`6.77%` late delivery)
