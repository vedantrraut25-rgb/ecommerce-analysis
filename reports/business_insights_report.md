# Olist E-Commerce Business Intelligence & Customer Retention Report

**Scope:** `99,441` orders (`2016-09` through `2018-10`), `96,478` delivered orders (`97.02%`), and `93,358` unique delivered customers (`customer_unique_id`).

---

## 1. Executive Summary

Olist generated **`R$ 15,419,773.75` in Gross Merchandise Value (GMV)** across `96,478` delivered orders (`R$ 13,221,498.11` product revenue + `R$ 2,198,275.64` freight), with an Average Order Value (AOV) of **`R$ 159.83`** and **`1.14` items per order**.

While top-line acquisition scaled strongly through late 2017 and early 2018—peaking in **November 2017 at `R$ 1,153,364.20` (+53.55% MoM)**—the marketplace faces two structural constraints:
1. **Severe repeat-purchase drop-off:** Only **`3.00%`** (`2,801` of `93,358`) of delivered customers bought more than once, leaving **`94.40%` of GMV** reliant on one-time acquisition.
2. **Regional delivery SLA disparity:** São Paulo (`SP`, `37.42%` of GMV) averages **`8.76` delivery days (`4.49%` late)**, whereas Rio de Janeiro (`RJ`, `13.33%` of GMV) and Bahia (`BA`, `3.83%` of GMV) experience **`12.11%`** and **`12.16%`** late deliveries with **`15.31`** and **`19.34`** average days.

---

## 2. Sales & Category Performance

![Monthly Delivered GMV and Order Volume](figures/01_monthly_gmv_and_orders.png)

- **Revenue concentration:** The top 15 categories generate **`76.34%`** of total product revenue (`R$ 13.22M`).
- **Leading categories:**
  - `health_beauty`: `R$ 1,233,131.72` (`9.33%` share, `9,465` units, `R$ 130.28` avg price)
  - `watches_gifts`: `R$ 1,166,176.98` (`8.82%` share, `5,859` units, `R$ 199.04` avg price)
  - `bed_bath_table`: `R$ 1,023,434.76` (`7.74%` share, `10,953` units, `R$ 93.44` avg price)
  - `sports_leisure`: `R$ 954,852.55` (`7.22%` share, `8,431` units)
  - `computers_accessories`: `R$ 888,724.61` (`6.72%` share, `7,644` units)
- **Payment behavior:** Credit cards drive **`78.46%`** of collected payment value (`R$ 12.10M`) with an average of **`3.50` installments**, followed by `boleto` (`17.96%`), `voucher` (`2.22%`), and `debit_card` (`1.35%`).

![Top 15 Product Categories](figures/02_top15_categories_revenue.png)

---

## 3. Geographic Revenue & Delivery SLA

![Top 10 States GMV vs Late Delivery Rate](figures/03_state_gmv_vs_late_delivery.png)

- **Southeast core (`SP`, `RJ`, `MG`):** Together account for **`62.55%`** of delivered GMV (`37.42%` + `13.33%` + `11.80%`).
- **Freight burden:** Freight averages **`14.26%`** of GMV overall, lowest in `SP` (`12.17%`) and highest among the top 10 states in `BA` (`16.50%`), `ES` (`15.43%`), and `RS` (`15.39%`).
- **Non-delivered leakage:** `1,107` orders remained in `shipped` status (`R$ 177,129.34` gross value), `625` were `canceled` (`R$ 143,255.60` payment value), and `609` were `unavailable` (`R$ 126,479.51` payment value).

---

## 4. Customer Retention & RFM Segmentation

![RFM Segment Comparison](figures/04_rfm_segments_overview.png)

| Segment | Customers | Customer Share | Total GMV (R$) | GMV Share | Avg Recency (Days) | Avg Frequency | Avg LTV (R$) |
|---|---:|---:|---:|---:|---:|---:|---:|
| **Recent High-Value** | 14,414 | 15.44% | 4,353,588.70 | 28.23% | 91.9 | 1.00 | 302.04 |
| **Hibernating** | 25,739 | 27.57% | 3,323,502.07 | 21.55% | 399.9 | 1.00 | 129.12 |
| **Need Attention** | 18,115 | 19.40% | 2,966,326.15 | 19.24% | 316.4 | 1.00 | 163.75 |
| **Promising** | 10,561 | 11.31% | 2,328,237.53 | 15.10% | 220.9 | 1.00 | 220.46 |
| **Recent Customers** | 21,728 | 23.27% | 1,583,931.84 | 10.27% | 90.3 | 1.00 | 72.90 |
| **Champions** | 983 | 1.05% | 366,509.87 | 2.38% | 88.7 | 2.18 | 372.85 |
| **At-Risk Repeaters** | 992 | 1.06% | 292,592.95 | 1.90% | 382.4 | 2.08 | 294.95 |
| **Loyal Customers** | 826 | 0.88% | 205,084.64 | 1.33% | 184.0 | 2.07 | 248.29 |

- **LTV multiplier on repeat buyers:** 2-order buyers average **`R$ 291.03`** LTV (`1.81x` single-order buyers at `R$ 160.73`), 3-order buyers average **`R$ 432.78`**, and 4+ order buyers average **`R$ 788.13`**.
- **Conversion window:** Among the `2,801` repeat customers, the **median gap between 1st and 2nd order is `29` days** (mean `81.2` days).

---

## 5. Strategic Recommendations

1. **Target the 30-day post-delivery window on `Recent High-Value` (`14,414` buyers, `28.23%` of GMV):**
   - Because the median repeat purchase occurs at **29 days**, trigger automated cross-sell / replenishment vouchers within **14–30 days** of delivery—prioritizing high-spend single-order buyers (`R$ 302.04` avg spend) in `health_beauty`, `bed_bath_table`, and `housewares`.
2. **Re-engage `At-Risk Repeaters` (`992` proven multi-order buyers, `R$ 294.95` LTV) & `Champions` (`983` buyers):**
   - Retain proven repeat buyers before churn; winning back even 20% of `At-Risk Repeaters` yields higher ROI than cold acquisition given their ~2.1x order frequency.
3. **Fix fulfillment & carrier SLAs in `RJ` (`12.11%` late) and `BA` (`12.16%` late):**
   - `RJ` alone represents `R$ 2.06M` (`13.33%` of GMV) yet suffers nearly **3x the late-delivery rate of `SP` (`4.49%`)**. Auditing carrier handoff times and incentivizing regional seller warehousing in Rio/Northeast Brazil directly protects repeat conversion.
4. **Recover `boleto` / `unavailable` checkout friction:**
   - Monitor the `609` `unavailable` orders (`R$ 126.48K` payment value) and `625` `canceled` orders (`R$ 143.26K` payment value) via real-time inventory sync before checkout confirmation.
5. **Preserve data-quality audit flags in BI reporting:**
   - Keep `has_timeline_anomaly` (`1,373` delivered orders with carrier/approval sequence lag) visible for ops auditing while continuing to measure end-to-end delivery from `order_purchase_timestamp` to `order_delivered_customer_date`.
