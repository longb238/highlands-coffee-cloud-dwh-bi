# Highlands Coffee — Omnichannel Retail & Store Operations Cloud DWH

**End-to-End Analytics Engineering & BI Case Study** | `Python` · `Google BigQuery` · `Kimball Star Schema` · `Power BI (DAX)`

- **Author:** Bui Phi Long — [Portfolio](https://portfolioda-jet.vercel.app) | [LinkedIn](https://linkedin.com/in/bui-philong-7178b1210)
- **Scale:** 1,464,312 rows · 10 source tables · 549,390 POS orders · 12 stores across 6 cities (01/2025 – 06/2026)

---

## 1. End-to-End Architecture
`CSV Feeds (10 Tables)` $\rightarrow$ `Python Ingestion (BigQuery SDK, Explicit Schema, Idempotent WRITE_TRUNCATE)` $\rightarrow$ `BigQuery Raw (6 SQL QA & Ledger Audits)` $\rightarrow$ `BigQuery Analytics (Kimball Star Schema + Pre-Aggregated mart_store_day)` $\rightarrow$ `Power BI 8-Screen Executive Suite (24 DAX Measures)`

### Key Engineering Highlights
- **Idempotent Cloud Ingestion (`ingestion/upload_to_bigquery.py`):** Automated batch ingestion into `highlands_raw` (`asia-southeast1`) with strict `SchemaField` enforcement (`REQUIRED` vs. `NULLABLE`) to eliminate autodetect type drift.
- **SQL Data Profiling & Accounting Audits (`sql/01_data_profiling_qa.sql`):** Verified 100% manifest parity (1,464,312 rows), zero duplicate PKs, zero orphan FKs, event timestamp chronology, and cross-day inventory continuity using `LAG(closing_qty) OVER (PARTITION BY store_id, ingredient_id ORDER BY activity_date)`.
- **Grain-Mismatch Resolution (`sql/04_mart_store_day.sql`):** Pre-aggregated order-level revenue, item-level COGS, and daily inventory waste via multi-CTEs to store-day grain before joining daily fixed OPEX (`labor`, `rent`, `utilities`, `marketing`), eliminating fixed-cost fan-out inflation.

![Kimball Star Schema](assets/star_schema_model.png)

---

## 2. Executive Power BI Suite (8 Screens)
Designed with the **75% Neutral – 15% Cool Data – 10% Brand/Alert** visual hierarchy and 24 standardized DAX measures:
1. **Home & Table of Contents:** Executive navigation & metadata scope.
2. **01. Overview:** **39.59B VND** Net Sales (**105.8%** Target Attainment), **+11.4%** Same-Store Sales Growth (SSSG YoY).
3. **02. Finance & Store P&L:** Full P&L waterfall from Gross Sales (41.93B) to **Store Contribution (10.65B VND | 26.7% margin)**.
4. **03. Channel & Promo Economics:** Delivery margin diagnostics & 30-day member repeat rate.
5. **04. Inventory & Bar Operations:** Perishable waste tracking & hourly **P90 Prep Time** (`PERCENTILEX.INC`) heatmap.
6. **05. Strategic Action Plan & 06. Business Glossary:** 30-60-90 day roadmap & interactive 24-measure DAX dictionary.

![Overview Dashboard](assets/03_overview.png)
![Store P&L Dashboard](assets/04_finance_store_pnl.png)

---

## 3. Quantified Business Impact (>528.8M VND / Quarter Recovery)
| Priority | Root Cause Identified | Recommended Action & Guardrail | Est. Quarterly Impact |
| :--- | :--- | :--- | :--- |
| **01. Promo PRM003** | 25% discount + non-refundable 25% app fee eroded unit contribution by **41%** (20,553 vs 35,076 VND) with zero incremental lift across 10 stores. | Terminate PRM003 at 10 baseline stores; cap ST003–ST004 at 10% (min basket ≥ 65K VND). Guardrail: Unit contribution ≥ 35K VND. | **+279.0 – 327.6M VND** |
| **02. Peak Staffing** | Cutting peak hours (`12h → 7.7h`) at ST001–ST002 spiked 11h–14h P90 prep time from **8.3 to 28.2 mins** and void rate to **8.6%** (saving 149K labor/day while losing 1.21M net sales/day). | Reallocate off-peak hours back to 12h lunch shifts (budget-neutral) + dedicated delivery packer. Guardrail: P90 prep ≤ 10 mins. | **+217.0M VND** |
| **03. Perishable Par-Level** | 19% daily over-ordering (`Received/Usage = 1.19x`) of fresh milk & pastries at ST007–ST008 drove waste ratio from **1.3% to 7.7%**. | Lock automated Par-level caps at 7-day trailing usage + 2% buffer with end-of-shift FIFO checks. Guardrail: Waste ratio ≤ 2.0%. | **+32.8M VND** |