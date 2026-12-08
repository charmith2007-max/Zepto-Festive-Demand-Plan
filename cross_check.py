import sqlite3

def fetch_rows(sql):
    conn = sqlite3.connect("zepto_festive.db")
    conn.row_factory = sqlite3.Row
    rows = [dict(r) for r in conn.execute(sql).fetchall()]
    conn.close()
    return rows

# ---- write your code below this line ----

rows = fetch_rows("""
SELECT w.week_no, w.sku_id, s.category, w.units_sold, w.stockout_days, c.season
FROM weekly_sales w
JOIN skus s ON w.sku_id = s.sku_id
JOIN calendar_weeks c ON w.week_no = c.week_no
""")

def clean_values(rows, sku_id, first_week, last_week):
    values = []
    for r in rows:
        if r["sku_id"] == sku_id and first_week <= r["week_no"] <= last_week and r["stockout_days"] == 0:
            values.append(r["units_sold"])
    return values

def mean_of(values):
    return sum(values) / len(values)

# Build distinct SKU ids and SKU -> category mapping
sku_ids = []
sku_category = {}
for r in rows:
    sid = r["sku_id"]
    if sid not in sku_category:
        sku_ids.append(sid)
        sku_category[sid] = r["category"]
sku_ids.sort()

failures = 0
lines = []

# 1. Cross-check every baseline (weeks 77-88)
sql_baselines_rows = fetch_rows("""
SELECT sku_id, ROUND(AVG(units_sold), 2) AS b
FROM weekly_sales
WHERE week_no BETWEEN 77 AND 88 AND stockout_days = 0
GROUP BY sku_id
""")
sql_baselines = {r["sku_id"]: r["b"] for r in sql_baselines_rows}

for sid in sku_ids:
    vals = clean_values(rows, sid, 77, 88)
    py_b = round(mean_of(vals), 2)
    sql_b = sql_baselines.get(sid)
    if py_b == sql_b:
        status = "OK"
    else:
        status = "MISMATCH"
        failures += 1
    lines.append(f"SKU {sid} | clean weeks {len(vals)} | baseline {py_b} | SQL {sql_b} | {status}")

# 2. Cross-check stock-out incidence by season
total_by_season = {}
affected_by_season = {}
for r in rows:
    season = r["season"]
    if season not in total_by_season:
        total_by_season[season] = 0
        affected_by_season[season] = 0
    total_by_season[season] += 1
    if r["stockout_days"] > 0:
        affected_by_season[season] += 1

sql_incidence_rows = fetch_rows("""
WITH total_by_season AS (
    SELECT cw.season, COUNT(*) AS total_sku_weeks
    FROM weekly_sales ws
    JOIN calendar_weeks cw ON ws.week_no = cw.week_no
    GROUP BY cw.season
),
affected_by_season AS (
    SELECT cw.season, COUNT(*) AS affected_sku_weeks
    FROM weekly_sales ws
    JOIN calendar_weeks cw ON ws.week_no = cw.week_no
    WHERE ws.stockout_days > 0
    GROUP BY cw.season
)
SELECT t.season, ROUND(a.affected_sku_weeks * 100.0 / t.total_sku_weeks, 2) AS incidence_pct
FROM total_by_season t
JOIN affected_by_season a ON t.season = a.season
""")
sql_incidence = {r["season"]: r["incidence_pct"] for r in sql_incidence_rows}

for season in sorted(total_by_season.keys()):
    pct = round(affected_by_season[season] * 100.0 / total_by_season[season], 2)
    if pct != sql_incidence.get(season):
        failures += 1
    lines.append(f"{season} | stock-out incidence {pct}%")

# 3. Cross-check category uplift
cat_uplifts = {}
for sid in sku_ids:
    pre_vals = clean_values(rows, sid, 25, 36)
    fest_vals = clean_values(rows, sid, 37, 40)
    if len(pre_vals) > 0 and len(fest_vals) > 0:
        uplift = mean_of(fest_vals) / mean_of(pre_vals)
        cat = sku_category[sid]
        if cat not in cat_uplifts:
            cat_uplifts[cat] = []
        cat_uplifts[cat].append(uplift)

sql_uplift_rows = fetch_rows("""
WITH bp AS (SELECT sku_id, AVG(units_sold) AS a FROM weekly_sales WHERE week_no BETWEEN 25 AND 36 AND stockout_days = 0 GROUP BY sku_id),
fp AS (SELECT sku_id, AVG(units_sold) AS a FROM weekly_sales WHERE week_no BETWEEN 37 AND 40 AND stockout_days = 0 GROUP BY sku_id)
SELECT s.category, AVG(fp.a / bp.a) AS u FROM skus s JOIN bp ON s.sku_id = bp.sku_id JOIN fp ON s.sku_id = fp.sku_id GROUP BY s.category
""")
sql_uplifts = {r["category"]: r["u"] for r in sql_uplift_rows}

for cat in sorted(cat_uplifts.keys()):
    py_u = mean_of(cat_uplifts[cat])
    sql_u = sql_uplifts.get(cat)
    if sql_u is None or abs(py_u - sql_u) >= 0.0001:
        status = "MISMATCH"
        failures += 1
    else:
        status = "OK"
    lines.append(f"{cat} | uplift {round(py_u, 4)} | SQL {round(sql_u, 4)} | {status}")

if failures == 0:
    lines.append("ALL CHECKS PASSED")
else:
    lines.append(f"CHECKS FAILED: {failures}")

print("\n".join(lines))
