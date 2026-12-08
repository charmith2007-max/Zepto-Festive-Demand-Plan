# Festive Inventory Stocking-Risk Decision Memo

*Note: All figures are from a simulated dataset for this exercise and do not represent real Zepto operational data.*

## Headline

Five of eight Focus-List SKUs fall below 0.80 cover probability for weeks 89–92, requiring 2,117 additional weekly units to reach full statistical cover (`planned + 2 × planned_sd`).

## Context

Category leads must finalize weekly supplier commitments before weeks 89–92. Across 20 active SKUs, committed weekly units trail planned weekly units in Sweets & Mithai (9,800 vs 10,290; -4.76%) and Pooja & Decor (7,030 vs 7,356; -4.43%), while exceeding plan in Dry Fruits & Gifting (6,090 vs 5,894; +3.33%) and Snacks & Beverages (10,250 vs 10,116; +1.32%). Stock-out incidence was 22.50% in festive weeks (18/80 SKU-weeks) vs 6.01% in regular weeks (101/1,680), with causes unknown from this dataset.

## Insight

Three Focus SKUs meet 0.80 cover: SKU 20 (0.94), SKU 6 (0.84), and SKU 10 (0.82). Five need top-ups: SKU 19 (0.26; 777 units), SKU 1 (0.29; 535), SKU 17 (0.47; 429), SKU 11 (0.66; 249), and SKU 13 (0.74; 127). Hold-back checks (weeks 73–84 baseline vs 85–88 actuals) showed category gaps of -3.37% to +2.12%. All eight Focus SKUs passed the `shape_flag` screen, with none marked `Review`. The largest mean–median gap was SKU 19 at 52.67 (0.43 × sd). This screen does not establish that demand is normally distributed; the bell-curve assumption remains a modelling limitation.
## Recommendation

- **Increase** orders by 2,117 weekly units across SKUs 19, 1, 17, 11, and 13 using the statistical coverage target — **Category Leads**, due before Week 89.
- **Confirm** lead time and allocation for SKU 21 (zero history, null lead time) — **Supply Planning Lead**, due before Week 89.

## Limitations

1. **Simulated dataset:** The 88-week history, prices, and commitments are synthetically generated (`seed = 2026`) and cannot be generalized to real Zepto operations.
2. **Coverage model vs. demand forecast:** Top-up quantities (`planned + 2 × planned_sd - committed`) reflect a statistical coverage buffer assuming normal demand and constant variance scaling (`sd × category_uplift`), not a guaranteed demand forecast.
3. **Unknown stock-out and variance causes:** The dataset records `stockout_days` and `units_sold` only; whether past stock-outs stemmed from supplier delays, warehouse capacity, or demand spikes is **cause unknown**.
4. **New launch blind spot (SKU 21):** Millet Ladoo Gift Box 300 g has zero historical sales and `NULL` `lead_time_days`, so statistical baseline and uplift methods cannot size its festive order.
5. **Small festive sample:** Clean festive history comes from only four prior festive weeks (weeks 37–40), and some SKUs had fewer than 12 clean baseline weeks in weeks 77–88.
