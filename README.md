# Zepto Festive Demand Plan — SQL, Python & Spreadsheet Stocking-Risk Review

> **Disclaimer:** All data in this repository is **simulated** (`random.Random(2026)`) for an analytical exercise and does **not** represent real Zepto operational or sales data.

## Project Objective

Prepare a defensible four-week festive inventory plan (weeks 89–92) from 88 weeks of simulated historical sales across 20 active SKUs (plus 1 new launch) in four categories: **Sweets & Mithai**, **Dry Fruits & Gifting**, **Snacks & Beverages**, and **Pooja & Decor**.

Specifically, this project:
1. Estimates clean-week baseline demand per SKU (excluding stocked-out weeks that understate true demand).
2. Computes festive demand uplift per category from prior festive weeks (37–40) vs pre-festive weeks (25–36).
3. Compares planned weekly demand against supplier-committed quantities.
4. Independently cross-checks all SQL calculations in pure Python.
5. Quantifies stocking-risk (`cover_probability`) and recommended statistical top-up quantities for the 8 highest-volume Focus-List SKUs in an Excel workbook.
6. Summarizes findings and limitations in a concise decision memo.

## Repository Structure

```text
Zepto-Festive-Demand-Plan/
├── generate_data.py            # Deterministic SQLite data generator (seed 2026)
├── zepto_festive.db            # Generated SQLite database
├── verify.sql                  # Table row counts & calendar season check
├── 01_foundations.sql          # Foundational SQL queries (WHERE, LIKE, IS NULL, etc.)
├── 02_aggregation_joins.sql    # INNER/LEFT JOINs & seasonal stock-out incidence
├── 03_ranking_windows.sql      # Focus List (ROW_NUMBER) & running total (SUM OVER)
├── 04_plan.sql                 # Multi-CTE demand plan & all-weeks uplift comparison
├── 05_holdback.sql             # Hold-back validation (weeks 73–84 vs 85–88)
├── 06_index.sql                # EXPLAIN QUERY PLAN before/after idx_ws_sku
├── sku_plan.csv                # Exported 20-SKU demand plan (unedited)
├── focus_weeks.csv             # Exported 92 clean rows for Focus SKUs (weeks 77–88)
├── cross_check.py              # Independent Python verification script
├── python_check_output.txt     # Output of cross_check.py (ALL CHECKS PASSED)
├── Zepto_Festive_Analysis.xlsx # 4-sheet risk workbook with live Excel formulas & CF
├── docs/
│   └── decision_memo.md        # Concise decision memo & limitations
├── ai_log.md                   # AI prompt log, draft fixes & validation note
└── README.md                   # Project overview & reproduction guide
```

## Tools & Technologies Used

- **SQLite** (via Python 3.14 built-in `sqlite3`, SQLite 3.50.4)
- **Python 3.14** (standard library + `openpyxl 3.1.5` for `.xlsx` generation)
- **Microsoft Excel / LibreOffice Calc / Google Sheets** compatible `.xlsx` formulas (`SUMIF`, `COUNT`, `AVERAGE`, `MEDIAN`, `STDEV`, `SQRT`, `VLOOKUP`, `NORM.DIST`, `IF`, `OR`, `ROUND`, `AND`)

## How to Reproduce (Windows PowerShell)

1. **Generate the database:**
   ```powershell
   python generate_data.py
   ```
2. **Run SQL verification & analysis scripts** (using Python's built-in `sqlite3` module):
   ```powershell
   python -c "import sqlite3; conn=sqlite3.connect('zepto_festive.db'); print(conn.execute('SELECT COUNT(*) FROM weekly_sales').fetchone())"
   ```
   *(All SQL scripts `verify.sql` and `01_foundations.sql`–`06_index.sql` can be executed statement-by-statement via `sqlite3` or any SQLite client against `zepto_festive.db`.)*
3. **Run the Python cross-check:**
   ```powershell
   python cross_check.py | Out-File -FilePath python_check_output.txt -Encoding utf8
   ```
   Expected final line: `ALL CHECKS PASSED`.
4. **Open and recalculate the Excel workbook:**
   - Open `Zepto_Festive_Analysis.xlsx` in Microsoft Excel, LibreOffice Calc, or Google Sheets to trigger full formula recalculation and view conditional formatting on `Focus Stats` (`Q2:Q9`).

## Key Findings

- **Stock-out distortion:** Stock-out incidence was **22.50%** in festive weeks (18/80 SKU-weeks) vs **6.01%** in regular weeks (101/1,680). Ignoring stock-outs depresses estimated category uplifts (e.g., Pooja & Decor drops from `3.0651` to `2.8552`).
- **Category commitments vs. plan:**
  - *Dry Fruits & Gifting:* `6,090` committed vs `5,894` planned (`+3.33%`)
  - *Pooja & Decor:* `7,030` committed vs `7,356` planned (`-4.43%`)
  - *Snacks & Beverages:* `10,250` committed vs `10,116` planned (`+1.32%`)
  - *Sweets & Mithai:* `9,800` committed vs `10,290` planned (`-4.76%`)
- **Hold-back check (weeks 73–84 baseline vs 85–88 actuals):** Category average gaps ranged from `-3.37%` to `+2.12%`.
- **Focus-List stocking risk (8 SKUs):**
  - **Covered (≥ 0.80 probability):** SKU 20 (`0.94`), SKU 6 (`0.84`), SKU 10 (`0.82`).
  - **Top-up needed (< 0.80 probability):** SKU 19 (`0.26`, +777 units), SKU 1 (`0.29`, +535), SKU 17 (`0.47`, +429), SKU 11 (`0.66`, +249), SKU 13 (`0.74`, +127) — **2,117 total top-up units**.
  - **Shape check:** All 8 Focus SKUs passed `shape_flag` as `OK` (largest gap: SKU 19 at `52.67`, ≈ `0.43 × sd`).

## Recommendations & Limitations

- See [docs/decision_memo.md](docs/decision_memo.md) for action items (with owner roles and due dates) and full analytical limitations.
- Key limitations include the simulated nature of the dataset, unrecorded stock-out causes (*cause unknown*), reliance on normal-distribution and variance-scaling assumptions (`planned_sd = sd × category_uplift`), and zero historical data for new launch SKU 21.
