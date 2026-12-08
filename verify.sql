-- Verification Results (recorded after running verify.sql against zepto_festive.db):
-- Table counts:
--   skus:             21
--   calendar_weeks:   92
--   weekly_sales:     1760
--   committed_orders: 20
-- Calendar weeks by season:
--   Festive: 8
--   Regular: 84

-- 1. Row counts for all four tables
SELECT 'skus' AS table_name, COUNT(*) AS row_count FROM skus
UNION ALL
SELECT 'calendar_weeks', COUNT(*) FROM calendar_weeks
UNION ALL
SELECT 'weekly_sales', COUNT(*) FROM weekly_sales
UNION ALL
SELECT 'committed_orders', COUNT(*) FROM committed_orders;

-- 2. Calendar weeks breakdown by season
SELECT season, COUNT(*) AS week_count
FROM calendar_weeks
GROUP BY season
ORDER BY season;
