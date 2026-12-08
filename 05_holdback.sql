-- Hold-back validation: clean weeks 73-84 baseline vs all rows in weeks 85-88
WITH holdback_baseline AS (
    SELECT
        sku_id,
        AVG(units_sold) AS baseline_units
    FROM weekly_sales
    WHERE week_no BETWEEN 73 AND 84
      AND stockout_days = 0
    GROUP BY sku_id
),
holdback_actual AS (
    SELECT
        sku_id,
        AVG(units_sold) AS actual_units
    FROM weekly_sales
    WHERE week_no BETWEEN 85 AND 88
    GROUP BY sku_id
)
SELECT
    s.category,
    COUNT(s.sku_id) AS sku_count,
    ROUND(AVG((ha.actual_units - hb.baseline_units) * 100.0 / hb.baseline_units), 2) AS avg_gap_pct
FROM skus s
JOIN holdback_baseline hb ON s.sku_id = hb.sku_id
JOIN holdback_actual ha ON s.sku_id = ha.sku_id
GROUP BY s.category
ORDER BY s.category;
