# Zepto Festive Demand Plan — SQL, Python & Spreadsheet Stocking-Risk Review

Zepto's festive season starts next week, and the category leads are planning its four weeks. For every one of the 20 SKUs on sale across Sweets & Mithai, Dry Fruits & Gifting, Snacks & Beverages and Pooja & Decor, they have already committed a weekly purchase quantity to suppliers — and they need to know, before the season starts, which commitments are safe and which will run out. The difficulty is that last year's festive sales are a misleading guide: festive weeks are exactly the weeks when popular SKUs stock out, so the units recorded understate what customers actually wanted. A planner who reads those raw numbers at face value under-orders precisely the SKUs that matter most.

You are the analyst asked to turn 88 weeks of sales history into a defensible festive plan. You will build one small deterministic database, derive a baseline-and-uplift plan for every SKU in SQL, cross-check the headline numbers independently in Python, and then put a confidence range and a stock-out probability on the eight highest-volume festive SKUs in a spreadsheet before writing a one-page decision memo for the category leads. All data in this project is simulated for the exercise and does not describe real Zepto sales.

This is a single, connected analysis, not three exercises. Part A builds the database, the plan table and the CSV exports. Part B re-derives Part A's key numbers in Python from the same database and must agree with them. Part C imports Part A's exact CSV exports into a spreadsheet, quantifies the risk on each focus SKU, and ends in the decision memo. Each Part's output is the next Part's fixed input.

Every task below can be completed with free tools; wherever a tool has a paid tier, a free route is named. You will never need a paid account, a paid API key or a credit card.

Total marks: 100 · One deliverable: a single public GitHub repository containing the SQLite database and SQL scripts, a Python cross-check script and its output, a spreadsheet workbook (.xlsx), the CSV exports, a decision memo, and an AI-assisted-workflow log.

## Submission Guidelines (read first)

- This project has exactly one submission: a public GitHub repository link. Everything for Parts A, B and C lives inside that one repo — there is no separate submission per Part.
- One branch only. All of the project's work must live on a single branch named `main`, and the link you submit must point to that exact branch (for example, a link ending in `/tree/main`, or the repository's default page when `main` is the default branch). A link to any other branch, or a link that does not clearly resolve to `main`, will not be graded.
- One link, nothing embedded. The repository must contain the entire graded deliverable. Do not place any other link inside it for a grader to open — no shared spreadsheet link, no notebook link, no cloud-drive link, no second repository. Any other link inside your submission will not be opened or graded. Work you do in a live tool (for example Google Sheets) is captured inside the repo: download the finished workbook as `.xlsx` and commit it.
- No images, screenshots, PDFs, slide decks, presentations, video or audio are required or accepted anywhere in this project. Every artifact is a committed text, code, CSV or `.xlsx` file. You may describe a chart or screen in words.
- Free tools are sufficient for every task:
  - SQLite, through Python's built-in `sqlite3` module (already included with any Python 3 installation), or any free online SQL sandbox. The window-function queries need SQLite 3.25 or newer — check with `SELECT sqlite_version();`.
  - Python 3 (Python 3.9 or newer), run locally or in a free Google Colab notebook. Commit the plain `.py` file; do not submit a notebook link.
  - Spreadsheet: Google Sheets (free) covers every formula in this brief. If you prefer Excel, any existing licence is fine. If you build in Google Sheets, use File > Download > Microsoft Excel (.xlsx) before committing.
  - Any AI chat assistant (a free ChatGPT, Claude or Gemini account is enough) for the one AI-assisted task. No paid API key is needed anywhere because nothing in this project is deployed.
  - No documentation tool account (Confluence, Notion, etc.) is needed — the memo and logs are plain Markdown files in the repo.
- Originality: your SQL, Python, spreadsheet formulas, memo and log must be your own work product for this brief. Do not submit another learner's files.
- Submit your one repository link by the end of the project window.

## Part A — SQL: Baseline, Festive Uplift & Plan Table (40 marks)

Everything you export at the end of this Part is the fixed input for Parts B and C. Do not regenerate the database with a different seed, and do not edit an exported CSV by hand once it is written.

Platform-syntax note. The database is SQLite. Two behaviours matter in this Part. First, SQLite has no built-in standard-deviation function, so none of the SQL tasks ask for one (the spreadsheet and Python Parts compute it). Second, `AVG()` returns a decimal, but dividing one integer column by another integer column truncates to a whole number — whenever you compute a percentage or ratio from two integer values, multiply by `100.0` first or divide averages (which are already decimals).

The calendar. History covers weeks 1–88. Weeks 37–40 are last year's festive weeks. Weeks 89–92 are the coming festive weeks — the four weeks you are planning for; they have no sales rows yet but exist in `calendar_weeks`.

Definitions used throughout this brief (use them exactly):

- A clean week for a SKU is a row of `weekly_sales` where `stockout_days = 0`. Weeks with a stock-out understate demand, so every baseline and uplift below is computed from clean weeks only unless a task says otherwise.
- `baseline_units` for a SKU = the average `units_sold` over its clean weeks in weeks 77–88.
- SKU-level uplift = (average `units_sold` over the SKU's clean weeks in weeks 37–40) ÷ (average `units_sold` over the SKU's clean weeks in weeks 25–36). A SKU with no clean festive week or no clean pre-festive week has no uplift and is left out of the category average.
- `category_uplift` = the plain average of the SKU-level uplifts of the SKUs in that category.
- `planned_weekly_units` = `ROUND(baseline_units * category_uplift, 0)`. SQLite's `ROUND` returns a decimal even when asked for 0 places, so this column exports as, for example, `3289.0`; that is expected, and the export must stay unedited.

### Tasks

1. Generate the database. Create a new repo folder, save the script below as `generate_data.py`, and run it exactly as written (`python3 generate_data.py`). Do not change the seed or any fixed list — every checkpoint number in this brief depends on this exact, deterministic output.

```python
import sqlite3
import random
from datetime import date, timedelta

rng = random.Random(2026)

conn = sqlite3.connect("zepto_festive.db")
cur = conn.cursor()

cur.executescript("""
DROP TABLE IF EXISTS skus;
DROP TABLE IF EXISTS calendar_weeks;
DROP TABLE IF EXISTS weekly_sales;
DROP TABLE IF EXISTS committed_orders;

CREATE TABLE skus (
    sku_id INTEGER PRIMARY KEY,
    sku_name TEXT NOT NULL,
    category TEXT NOT NULL,
    unit_price_inr INTEGER NOT NULL,
    lead_time_days INTEGER
);
CREATE TABLE calendar_weeks (
    week_no INTEGER PRIMARY KEY,
    week_start TEXT NOT NULL,
    season TEXT NOT NULL
);
CREATE TABLE weekly_sales (
    week_no INTEGER NOT NULL,
    sku_id INTEGER NOT NULL,
    units_sold INTEGER NOT NULL,
    stockout_days INTEGER NOT NULL,
    PRIMARY KEY (week_no, sku_id),
    FOREIGN KEY (week_no) REFERENCES calendar_weeks(week_no),
    FOREIGN KEY (sku_id) REFERENCES skus(sku_id)
);
CREATE TABLE committed_orders (
    sku_id INTEGER PRIMARY KEY,
    committed_weekly_units INTEGER NOT NULL,
    FOREIGN KEY (sku_id) REFERENCES skus(sku_id)
);
""")

# (sku_id, name, category, price, lead_time_days, base_weekly_units)
sku_rows = [
    (1,  "Kaju Katli 250 g",            "Sweets & Mithai",     320, 3, 900),
    (2,  "Soan Papdi 500 g",            "Sweets & Mithai",     210, 3, 700),
    (3,  "Gulab Jamun Tin 1 kg",        "Sweets & Mithai",     260, 4, 520),
    (4,  "Motichoor Ladoo 500 g",       "Sweets & Mithai",     280, 3, 430),
    (5,  "Almonds 500 g",               "Dry Fruits & Gifting", 480, 5, 640),
    (6,  "Cashew Nuts 500 g",           "Dry Fruits & Gifting", 520, 5, 560),
    (7,  "Assorted Dry Fruit Box 1 kg", "Dry Fruits & Gifting", 990, 6, 300),
    (8,  "Pistachio 250 g",             "Dry Fruits & Gifting", 450, 5, 240),
    (9,  "Namkeen Mix 400 g",           "Snacks & Beverages",  140, 2, 1500),
    (10, "Potato Chips Family Pack",    "Snacks & Beverages",   60, 2, 2100),
    (11, "Cola 2 L",                    "Snacks & Beverages",   95, 2, 1800),
    (12, "Roasted Makhana 100 g",       "Snacks & Beverages",  120, 2, 800),
    (13, "Diya Set (12 pcs)",           "Pooja & Decor",        99, 4, 350),
    (14, "Rangoli Colour Pack",         "Pooja & Decor",        75, 4, 220),
    (15, "Pooja Thali Set",             "Pooja & Decor",       349, 5, 160),
    (16, "LED Fairy Lights 10 m",       "Pooja & Decor",       299, 6, 280),
    (17, "Incense Sticks (6 packs)",    "Pooja & Decor",       110, 3, 900),
    (18, "Toran Door Hanging",          "Pooja & Decor",       199, 5, 130),
    (19, "Ghee 1 L",                    "Sweets & Mithai",     640, 4, 1100),
    (20, "Dates 500 g",                 "Dry Fruits & Gifting", 260, 4, 700),
]
# New launch with no sales history and no confirmed lead time yet
new_launch = (21, "Millet Ladoo Gift Box 300 g", "Sweets & Mithai", 340, None)

cur.executemany("INSERT INTO skus VALUES (?,?,?,?,?)", [r[:5] for r in sku_rows])
cur.execute("INSERT INTO skus VALUES (?,?,?,?,?)", new_launch)

week1_start = date(2025, 2, 10)
FESTIVE = set(range(37, 41)) | set(range(89, 93))
cal = []
for w in range(1, 93):
    cal.append((w, (week1_start + timedelta(days=7 * (w - 1))).isoformat(),
                "Festive" if w in FESTIVE else "Regular"))
cur.executemany("INSERT INTO calendar_weeks VALUES (?,?,?)", cal)

UPLIFT = {"Sweets & Mithai": 2.4, "Dry Fruits & Gifting": 2.0,
          "Snacks & Beverages": 1.4, "Pooja & Decor": 3.0}

sales = []
for w in range(1, 89):
    for (sid, name, cat, price, lead, base) in sku_rows:
        level = base * (1 + 0.002 * w)
        if w in FESTIVE:
            level *= UPLIFT[cat]
        noise = max(0.5, rng.gauss(1.0, 0.08))
        p_stockout = 0.30 if w in FESTIVE else 0.05
        if rng.random() < p_stockout:
            days = rng.randint(1, 3)
        else:
            days = 0
        units = int(round(level * noise * (1 - days / 7.0)))
        sales.append((w, sid, units, days))
cur.executemany("INSERT INTO weekly_sales VALUES (?,?,?,?)", sales)

COMMITTED = {1: 2300, 2: 1900, 3: 1400, 4: 1100, 5: 1450, 6: 1500, 7: 700, 8: 540,
             9: 2450, 10: 3700, 11: 2900, 12: 1200, 13: 1330, 14: 700, 15: 500,
             16: 900, 17: 3200, 18: 400, 19: 3100, 20: 1900}
cur.executemany("INSERT INTO committed_orders VALUES (?,?)", list(COMMITTED.items()))

conn.commit()
conn.close()
print("zepto_festive.db created.")
```

Commit `generate_data.py` and the resulting `zepto_festive.db` (a grader must be able to open the actual database file; it is small).

2. Verify the data. In `verify.sql`, run `SELECT COUNT(*)` on all four tables, plus a `GROUP BY season` count on `calendar_weeks`, and keep the results as comments at the top of the file. You should see 21 SKUs, 92 calendar weeks, 1760 weekly sales rows, 20 committed orders, and 8 Festive vs 84 Regular weeks.

3. Foundational queries in `01_foundations.sql`, each as its own labelled query: (a) `WHERE` — SKUs in the Pooja & Decor category; (b) `DISTINCT` — the list of categories; (c) `ORDER BY` + `LIMIT` — the 3 highest-priced SKUs; (d) `IN` — SKUs whose category is either Sweets & Mithai or Pooja & Decor; (e) `BETWEEN` — SKUs priced from 100 to 300 INR inclusive; (f) `LIKE` with `%` — SKUs whose name contains `Box`; (g) `IS NULL` — SKUs with no confirmed `lead_time_days`; (h) a temporary column with an alias and `ROUND` — each SKU's name, price and `ROUND(unit_price_inr * 0.18, 2) AS tax_amount`.

4. Aggregation and joins in `02_aggregation_joins.sql`: (a) an `INNER JOIN` of `weekly_sales` to `skus`, `GROUP BY category`, returning `SUM(units_sold) AS total_units` and `SUM(stockout_days) AS total_stockout_days`, keeping only categories with `HAVING SUM(units_sold) > 300000`, ordered by `total_units` descending; (b) a `LEFT JOIN` of `skus` to `weekly_sales`, `GROUP BY` SKU, returning `COUNT(ws.week_no) AS sku_weeks` (count the joined table's column, not `*`), ordered ascending so the SKU with no history surfaces first; (c) stock-out incidence by season. Using two CTEs and a `JOIN` to `calendar_weeks`, return for each season: the number of SKU-weeks, the number with `stockout_days > 0`, and `affected * 100.0 / total` rounded to 2 decimals as `incidence_pct`.

5. Ranking and window functions in `03_ranking_windows.sql`: (a) the Focus List — the top 2 SKUs in each category by total `units_sold` across weeks 37–40. Compute the totals, rank within category with `ROW_NUMBER() OVER (PARTITION BY category ORDER BY ... DESC)` inside a CTE, and filter to `rank <= 2` in an outer query (a window result cannot be filtered in the same query's `WHERE`). This returns 8 SKUs and is reused in Task 6 and Part C; (b) a running total: for category Sweets & Mithai only, network `units_sold` per week for weeks 33–40, with `SUM(units) OVER (ORDER BY week_no) AS running_units`.

6. Plan table and exports in `04_plan.sql`: (a) using CTEs (one each for the pre-festive baseline, the festive weeks, the SKU-level uplift, the category uplift and the current baseline), build one result with one row per SKU that has sales: `sku_id`, `sku_name`, `category`, `clean_weeks` (the number of clean weeks counted into `baseline_units`), `baseline_units` (rounded to 2 decimals), `category_uplift` (rounded to 4 decimals), `planned_weekly_units`, and `committed_weekly_units` (joined from `committed_orders`). Export it, unedited, to `sku_plan.csv` with exactly those 8 columns, ordered by `sku_id`; (b) export to `focus_weeks.csv` the clean rows (`stockout_days = 0`) of the 8 Focus-List SKUs for weeks 77–88, with columns exactly `week_no`, `sku_id`, `sku_name`, `category`, `units_sold`, ordered by `sku_id` then `week_no`; (c) a second query (same file) that recomputes `category_uplift` without the `stockout_days = 0` filter anywhere — every row counts — and returns `category`, `category_uplift_all_weeks` (4 decimals). Compare it to your clean-week `category_uplift` in a comment in the file.

7. Hold-back check in `05_holdback.sql`. Test the baseline method on weeks whose outcome is already known: for each SKU, compute the average over its clean weeks in weeks 73–84, and compare it to the SKU's average `units_sold` (all rows, clean or not) in weeks 85–88. For each category return the number of SKUs and the average of `(actual - baseline) * 100.0 / baseline` rounded to 2 decimals as `avg_gap_pct`.

8. Index. In `06_index.sql`, run `EXPLAIN QUERY PLAN SELECT * FROM weekly_sales WHERE sku_id = 13;` before and after `CREATE INDEX idx_ws_sku ON weekly_sales(sku_id);` and record both plans as comments, with one sentence on why `sku_id` suits an index.

### Acceptance criteria (your submission is complete when…)

- `zepto_festive.db` is committed and shows exactly 21 SKUs, 92 calendar weeks, 1760 weekly sales rows and 20 committed orders.
- Task 3 has one runnable query per item (a)–(h); the `IS NULL` query returns exactly one SKU (`sku_id` 21) and the `LIKE` query returns exactly two (`sku_id` 7 and 21).
- Task 4(a) returns exactly two categories: Snacks & Beverages (589886 units) and Sweets & Mithai (365161 units). Task 4(b) shows `sku_id` 21 first with `sku_weeks = 0` and every other SKU with 88. Task 4(c) shows Festive at 18 of 80 SKU-weeks (22.5%) and Regular at 101 of 1680 (6.01%).
- Task 5(a) returns exactly these 8 `sku_ids`: 20 and 6 (Dry Fruits & Gifting), 17 and 13 (Pooja & Decor), 10 and 11 (Snacks & Beverages), 19 and 1 (Sweets & Mithai). Task 5(b) ends at a running total of 49937.
- `sku_plan.csv` has 20 rows and the 8 stated columns; its `category_uplift` values are 2.0771 (Dry Fruits & Gifting), 3.0651 (Pooja & Decor), 1.4270 (Snacks & Beverages) and 2.4028 (Sweets & Mithai); `planned_weekly_units` for `sku_id` 19 is 3289 (exported as `3289.0`) and for `sku_id` 17 is 3215 (exported as `3215.0`). `focus_weeks.csv` has 92 rows.
- Task 6(c) gives all-weeks uplifts of 2.0073, 2.8552, 1.3723 and 2.2939 for the same four categories in the same order, and the comment explains in words why they are lower than the clean-week values.
- Task 7 returns `avg_gap_pct` of -3.37 (Dry Fruits & Gifting), -2.77 (Pooja & Decor), -1.15 (Snacks & Beverages) and 2.12 (Sweets & Mithai).
- `06_index.sql` records a full-table-scan plan before the index and an index-search plan after it.

## Part B — Python: Independent Cross-Check (25 marks)

Part A's plan rests on a handful of numbers. This Part re-derives them with a different tool, on the same database, so that a mistake in either implementation shows up as a mismatch. Everything here uses plain Python — lists, dictionaries, loops and functions.

### Tasks

1. Start from this block. Create `cross_check.py` and paste the block below at the very top, unchanged. It opens `zepto_festive.db` and returns query results as a list of dictionaries. Write all your own code below the marker comment.

```python
import sqlite3

def fetch_rows(sql):
    conn = sqlite3.connect("zepto_festive.db")
    conn.row_factory = sqlite3.Row
    rows = [dict(r) for r in conn.execute(sql).fetchall()]
    conn.close()
    return rows

# ---- write your code below this line ----
```

2. Load the rows. Below the marker, call `fetch_rows` once with this query and keep the result in a variable named `rows`:

```sql
SELECT w.week_no, w.sku_id, s.category, w.units_sold, w.stockout_days, c.season
FROM weekly_sales w
JOIN skus s ON w.sku_id = s.sku_id
JOIN calendar_weeks c ON w.week_no = c.week_no
```

3. Write two functions. `clean_values(rows, sku_id, first_week, last_week)` returns a list of `units_sold` for that SKU's clean weeks (`stockout_days == 0`) between the two week numbers inclusive. `mean_of(values)` returns the average of a list using `sum` and `len`.

4. Cross-check every baseline. Build the list of distinct SKU ids and a dictionary from SKU id to category by looping over `rows`. For each of the 20 SKUs, compute `baseline_units` in Python (weeks 77–88) rounded to 2 decimals, fetch the SQL baseline for all SKUs with this query, and compare:

```sql
SELECT sku_id, ROUND(AVG(units_sold), 2) AS b FROM weekly_sales
WHERE week_no BETWEEN 77 AND 88 AND stockout_days = 0 GROUP BY sku_id
```

Count every disagreement in a variable named `failures` (increase it with an `if/else`; do not stop the program on a mismatch).

5. Cross-check the stock-out incidence. Using only a loop and dictionaries over `rows`, count SKU-weeks and stock-out SKU-weeks per season, and compute `incidence_pct` (rounded to 2 decimals). Add 1 to `failures` for any season that differs from your Task 4(c) result.

6. Cross-check the category uplift. For each SKU with at least one clean week in 25–36 and one in 37–40, compute its SKU-level uplift in Python, collect the uplifts per category in a dictionary of lists, and average them. Fetch the SQL version with the query below and add 1 to `failures` for any category whose two values differ by 0.0001 or more:

```sql
WITH bp AS (SELECT sku_id, AVG(units_sold) AS a FROM weekly_sales WHERE week_no BETWEEN 25 AND 36 AND stockout_days = 0 GROUP BY sku_id),
fp AS (SELECT sku_id, AVG(units_sold) AS a FROM weekly_sales WHERE week_no BETWEEN 37 AND 40 AND stockout_days = 0 GROUP BY sku_id)
SELECT s.category, AVG(fp.a / bp.a) AS u FROM skus s JOIN bp ON s.sku_id = bp.sku_id JOIN fp ON s.sku_id = fp.sku_id GROUP BY s.category
```

7. Report. Build a list of text lines with f-strings — one per SKU (`SKU <id> | clean weeks <n> | baseline <x> | SQL <y> | OK` or `MISMATCH`), one per season (`<season> | stock-out incidence <p>%`), one per category (`<category> | uplift <py> | SQL <sql> | OK` or `MISMATCH`) — and finish with `ALL CHECKS PASSED` when `failures` is 0, otherwise `CHECKS FAILED: <failures>`. Print the lines with `"\n".join(lines)`, run `python3 cross_check.py > python_check_output.txt`, and commit both files.

### Acceptance criteria

- `cross_check.py` begins with the unchanged helper block and runs from top to bottom with no error.
- It defines `clean_values` and `mean_of`, uses only loops, dictionaries, lists and functions for the Python-side calculations (no query does the baseline, incidence or uplift arithmetic for the Python values), and counts disagreements in `failures`.
- `python_check_output.txt` has 20 SKU lines (all ending `OK`), two season lines (Festive 22.5%, Regular 6.01%), four category lines (all ending `OK`, with Python uplifts 2.0771, 3.0651, 1.427 and 2.4028), and a last line reading `ALL CHECKS PASSED`.

## Part C — Spreadsheet Stocking-Risk Review & Decision Memo (35 marks)

Using the exact `sku_plan.csv` and `focus_weeks.csv` exported in Part A — not a re-run of any query — quantify how safe each Focus-List commitment is, then write the decision.

Business rules for this Part (fixed — do not change them):

- A weekly demand estimate for a Focus SKU is `planned_weekly_units` from `sku_plan.csv`.
- Weekly demand variability scales with the demand level, so a SKU's festive standard deviation is `planned_sd = (standard deviation of its clean weekly units in weeks 77–88) × category_uplift`.
- A commitment is `Covered` when the probability that weekly demand does not exceed `committed_weekly_units` is at least 0.80, and `Top-up needed` otherwise.
- The full-cover level is `planned_weekly_units + 2 × planned_sd`; the top-up for a `Top-up needed` SKU is the full-cover level minus `committed_weekly_units`, rounded to whole units.

### Tasks

1. Import. In a new workbook, import `sku_plan.csv` into a sheet named `Plan` and `focus_weeks.csv` into a sheet named `Focus Weeks`, both unmodified.
2. Category View. Build a Pivot Table from `Plan` with `category` in Rows and the SUM of `planned_weekly_units` and the SUM of `committed_weekly_units` in Values. Beside it, add `gap = committed − planned` and `gap_pct = gap / planned` as formulas. If your Sheets pivot downloads as plain values rather than a live pivot, that is accepted as long as the grouped layout and totals are visible in the `.xlsx`.
3. Focus Stats. On a sheet named `Focus Stats`, list the 8 Focus-List SKUs (`sku_id`, `sku_name`, `category`). Because `Focus Weeks` is ordered by `sku_id` then `week_no`, each SKU's rows are one contiguous block. For each SKU compute from its block: `n_weeks` (`COUNT`), `baseline_mean` (`AVERAGE`), `median` (`MEDIAN`), `mean_minus_median` (`baseline_mean − median`), `sd` (`STDEV`), `standard_error` (`sd / SQRT(n_weeks)`), `margin_of_error` (`1.96 × standard_error`), and the 95% interval `ci_low`/`ci_high` (`baseline_mean ∓ margin_of_error`). Then pull `category_uplift`, `planned_weekly_units` and `committed_weekly_units` from `Plan` with `VLOOKUP` (exact match, `$`-anchored table range, so the formula can be dragged down all 8 rows).
4. Risk columns. Add `planned_sd` (the business rule above), `cover_probability` using `NORM.DIST(committed, planned, planned_sd, TRUE)` (if your sheet does not accept `NORM.DIST`, `NORMDIST` with the same four arguments gives the identical result), `status` with an `IF` against the 0.80 rule, `full_cover_level`, `topup_units` (zero for Covered SKUs), and `shape_flag` — `Review` when `mean_minus_median` is more than `0.5 × sd` above zero or more than `0.5 × sd` below zero, otherwise `OK` (use `IF` with `OR`). Apply conditional formatting to `cover_probability`: one fill below 0.80, a different fill at 0.80 or above. After downloading the `.xlsx`, open it and confirm the fills are still visible before you commit it.
5. Reconcile. Add a column `Matches Part A?`: `Yes` only where your `baseline_mean` (rounded to 2 decimals) and `n_weeks` both equal the `baseline_units` and `clean_weeks` values `Plan` holds for that SKU (look them up — do not retype). Any `No` is a construction error to find and fix before submitting.
6. Decision memo. Write `docs/decision_memo.md` for the category leads, no longer than 250 words in its Headline, Context, Insight and Recommendation sections combined, structured as:
   - Headline — one sentence stating the main finding with numbers.
   - Context — what is being decided and how the committed quantities compare with the plan, naming what every comparison is measured against (for example, "committed units vs planned units"), and stating the stock-out incidence in festive versus regular weeks.
   - Insight — which SKUs and categories carry the risk, what the hold-back check says about the method's accuracy, and what `shape_flag` says about the bell-curve assumption behind `NORM.DIST` (a SKU marked `Review` has a mean and median far enough apart to question it; say plainly if no SKU is marked).
   - Recommendation — action items that start with a verb, each with an owner role and a due date, grounded only in your numbers.
   - Limitations — a separate section, at least three specific limits of this analysis (for example what the data cannot show, assumptions that may not hold, alternative explanations). Where a cause is not known from the data, write "cause unknown" rather than inventing one. No hype words ("skyrocketing", "massive", etc.).
7. AI-assisted drafting and validation. Use a free AI chat assistant to draft the memo's Context, Insight and Recommendation text from a table of already-verified numbers that you paste in (ask for writing only — never for recomputation). In `ai_log.md` record: (i) the exact prompt, structured as Task, Context, Constraints, Format; (ii) at least two concrete problems you found in the AI's first draft (for example an invented cause, a vague comparison, a hype word, a mean used where a median was better) and the prompt change that fixed each — fix the prompt, not just the output; and (iii) a validation note with: title, sources, AI usage, manual checks actually performed, changes made, and analysis limits.

### Acceptance criteria

- `Plan` holds 20 data rows and `Focus Weeks` holds 92, both unmodified.
- The `Category View` pivot shows planned vs committed totals per category: Dry Fruits & Gifting 5894 vs 6090, Pooja & Decor 7356 vs 7030, Snacks & Beverages 10116 vs 10250, Sweets & Mithai 10290 vs 9800 (a mismatch means the wrong CSV or a formula error; a static, values-only pivot export is accepted).
- `Focus Stats` has all 8 SKUs, with working (not hardcoded) formulas for every column, `VLOOKUP` formulas using `$`-anchored ranges and exact match, and `Matches Part A?` reading `Yes` for all 8. Checkpoints: `sku_id` 19 has `n_weeks` 12, `baseline_mean` 1368.67, `sd` ≈ 122.27 and `cover_probability` ≈ 0.26; `sku_id` 20 has `cover_probability` ≈ 0.94; `sku_id` 17 has `cover_probability` ≈ 0.47. Overall, 3 SKUs are Covered (`sku_id` 20, 6 and 10) and 5 are Top-up needed, whose `topup_units` total about 2117 (each SKU within ±1 unit of rounding).
- `shape_flag` follows the stated `0.5 × sd` rule: no Focus SKU is marked `Review` (the largest gap is `sku_id` 19, with `mean_minus_median` ≈ 52.67, about `0.43 × sd`), and the memo says so rather than inventing a skew story.
- Conditional formatting is visible in the committed `.xlsx` on `cover_probability`.
- `docs/decision_memo.md` contains all five labelled sections, stays within the 250-word limit for the first four, uses numbers that agree with the workbook, names the benchmark of every comparison, states "cause unknown" wherever a cause is not in the data, and lists at least three limitations.
- `ai_log.md` contains a Task/Context/Constraints/Format prompt, at least two concrete first-draft problems each paired with a prompt fix, and a validation note with all six fields.

## Submission

Submit one link: your public GitHub repository, with all work on the `main` branch and the link pointing to that branch. The repository must contain, at minimum: `generate_data.py`, `zepto_festive.db`, `verify.sql`, `01_foundations.sql`, `02_aggregation_joins.sql`, `03_ranking_windows.sql`, `04_plan.sql`, `05_holdback.sql`, `06_index.sql`, `sku_plan.csv`, `focus_weeks.csv`, `cross_check.py`, `python_check_output.txt`, the spreadsheet workbook (`.xlsx`), `docs/decision_memo.md` and `ai_log.md`. Do not submit separate links or files per Part, and do not attach any image, screenshot, slide deck, video, audio or PDF. This one link is the whole deliverable: any other link placed inside it will not be opened or graded.
