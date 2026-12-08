-- Query plan BEFORE creating index
EXPLAIN QUERY PLAN
SELECT * FROM weekly_sales WHERE sku_id = 13;

-- Create index on sku_id
CREATE INDEX IF NOT EXISTS idx_ws_sku ON weekly_sales(sku_id);

-- Query plan AFTER creating index
EXPLAIN QUERY PLAN
SELECT * FROM weekly_sales WHERE sku_id = 13;

-- Recorded Query Plans (from executing against zepto_festive.db):
-- Before index: (2, 0, 216, 'SCAN weekly_sales')
-- After index:  (3, 0, 62, 'SEARCH weekly_sales USING INDEX idx_ws_sku (sku_id=?)')
-- Why sku_id suits an index:
-- Because weekly_sales has a composite primary key (week_no, sku_id) where sku_id is the second column,
-- filtering by sku_id alone cannot use the primary key efficiently and forces a full table scan;
-- indexing sku_id allows SQLite to jump directly to the matching SKU rows.
