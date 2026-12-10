# LinkedIn Portfolio Post Draft (Day 7)

Built an end-to-end **E-Commerce Business Intelligence & Customer Retention** project on the Olist Brazilian E-Commerce dataset (**99,441 orders** | **93,358 unique customers**) using **MySQL**, **Python (Pandas)**, and **Power BI**.

### What I Built
- **Data Profiling & Quality Auditing (Python):** Audited all 9 raw tables, resolved `customer_id` vs. `customer_unique_id` grain, kept & flagged `1,382` order timestamp sequence exceptions instead of dropping revenue, and preserved untranslated Portuguese categories via clean fallbacks.
- **SQL Analytical Warehouse (MySQL 8.0):** Designed raw tables, `LOAD DATA` scripts, fan-out-safe `fact_orders_clean` modeling (aggregating items and payments separately to prevent 1:N join duplication), and window-function SQL for MoM growth, cohorts, and RFM scoring.
- **Customer Retention & Power BI Layer:** Exported clean star-schema tables with DAX measures for executive sales, regional delivery SLAs, and RFM segmentation.

### 3 Key Findings
1. **Retention is the #1 growth lever:** Only **3.00%** (`2,801`) of delivered customers bought more than once, yet repeat buyers generate **1.81x–4.90x higher LTV** (`R$ 291`–`R$ 788` vs. `R$ 161`), with a **median 29-day window** between 1st and 2nd orders.
2. **High-value first-timers hold massive upside:** `Recent High-Value` single-order buyers make up **15.44% of customers** but drive **28.23% of GMV (`R$ 4.35M`)**—making a 14–30 day post-delivery retention campaign the highest-leverage experiment.
3. **Regional logistics gap:** While São Paulo (`37.42%` of GMV) achieves **8.76 avg delivery days (4.49% late)**, Rio de Janeiro (`13.33%` of GMV) hits **15.31 days (12.11% late)**—nearly 3x the late-delivery rate.

#DataAnalytics #BusinessIntelligence #SQL #MySQL #Python #PowerBI #RFM #CustomerRetention #PortfolioProject
