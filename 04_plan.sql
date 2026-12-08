-- (a) Demand Plan Table (export to sku_plan.csv)
WITH pre_festive_baseline AS (
    SELECT
        sku_id,
        AVG(units_sold) AS avg_pre_units
    FROM weekly_sales
    WHERE week_no BETWEEN 25 AND 36
      AND stockout_days = 0
    GROUP BY sku_id
),
festive_weeks AS (
    SELECT
        sku_id,
        AVG(units_sold) AS avg_festive_units
    FROM weekly_sales
    WHERE week_no BETWEEN 37 AND 40
      AND stockout_days = 0
    GROUP BY sku_id
),
sku_uplift AS (
    SELECT
        s.sku_id,
        s.category,
        f.avg_festive_units / p.avg_pre_units AS uplift
    FROM skus s
    JOIN pre_festive_baseline p ON s.sku_id = p.sku_id
    JOIN festive_weeks f ON s.sku_id = f.sku_id
),
category_uplift_cte AS (
    SELECT
        category,
        AVG(uplift) AS cat_uplift
    FROM sku_uplift
    GROUP BY category
),
current_baseline AS (
    SELECT
        sku_id,
        COUNT(*) AS clean_weeks,
        AVG(units_sold) AS avg_baseline_units
    FROM weekly_sales
    WHERE week_no BETWEEN 77 AND 88
      AND stockout_days = 0
    GROUP BY sku_id
)
SELECT
    s.sku_id,
    s.sku_name,
    s.category,
    cb.clean_weeks,
    ROUND(cb.avg_baseline_units, 2) AS baseline_units,
    ROUND(cu.cat_uplift, 4) AS category_uplift,
    ROUND(cb.avg_baseline_units * cu.cat_uplift, 0) AS planned_weekly_units,
    co.committed_weekly_units
FROM skus s
JOIN current_baseline cb ON s.sku_id = cb.sku_id
JOIN category_uplift_cte cu ON s.category = cu.category
JOIN committed_orders co ON s.sku_id = co.sku_id
ORDER BY s.sku_id;

-- (b) Focus Weeks Clean History (export to focus_weeks.csv)
WITH festive_totals AS (
    SELECT
        s.sku_id,
        s.category,
        SUM(ws.units_sold) AS total_units
    FROM weekly_sales ws
    JOIN skus s ON ws.sku_id = s.sku_id
    WHERE ws.week_no BETWEEN 37 AND 40
    GROUP BY s.sku_id, s.category
),
ranked_skus AS (
    SELECT
        sku_id,
        ROW_NUMBER() OVER (PARTITION BY category ORDER BY total_units DESC) AS category_rank
    FROM festive_totals
),
focus_list AS (
    SELECT sku_id
    FROM ranked_skus
    WHERE category_rank <= 2
)
SELECT
    ws.week_no,
    s.sku_id,
    s.sku_name,
    s.category,
    ws.units_sold
FROM weekly_sales ws
JOIN skus s ON ws.sku_id = s.sku_id
JOIN focus_list fl ON s.sku_id = fl.sku_id
WHERE ws.week_no BETWEEN 77 AND 88
  AND ws.stockout_days = 0
ORDER BY s.sku_id, ws.week_no;

-- (c) All-weeks category uplift comparison (no stockout_days = 0 filter)
WITH pre_festive_all AS (
    SELECT
        sku_id,
        AVG(units_sold) AS avg_pre_units
    FROM weekly_sales
    WHERE week_no BETWEEN 25 AND 36
    GROUP BY sku_id
),
festive_all AS (
    SELECT
        sku_id,
        AVG(units_sold) AS avg_festive_units
    FROM weekly_sales
    WHERE week_no BETWEEN 37 AND 40
    GROUP BY sku_id
),
sku_uplift_all AS (
    SELECT
        s.sku_id,
        s.category,
        f.avg_festive_units / p.avg_pre_units AS uplift
    FROM skus s
    JOIN pre_festive_all p ON s.sku_id = p.sku_id
    JOIN festive_all f ON s.sku_id = f.sku_id
)
SELECT
    category,
    ROUND(AVG(uplift), 4) AS category_uplift_all_weeks
FROM sku_uplift_all
GROUP BY category
ORDER BY category;

-- Comparison comment:
-- All-weeks category uplifts (Dry Fruits & Gifting: 2.0073, Pooja & Decor: 2.8552,
-- Snacks & Beverages: 1.3723, Sweets & Mithai: 2.2939) are lower than the clean-week
-- uplifts (2.0771, 3.0651, 1.4270, 2.4028) because stock-outs happen far more often
-- during festive weeks (22.50% vs 6.01% in regular weeks). Including stocked-out festive
-- weeks drags down recorded festive sales (the numerator) more than regular weeks,
-- artificially depressing the estimated festive uplift.
