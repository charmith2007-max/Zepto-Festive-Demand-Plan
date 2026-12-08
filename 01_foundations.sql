-- (a) WHERE: SKUs in the Pooja & Decor category
SELECT sku_id, sku_name, category, unit_price_inr
FROM skus
WHERE category = 'Pooja & Decor';

-- (b) DISTINCT: List of unique categories
SELECT DISTINCT category
FROM skus
ORDER BY category;

-- (c) ORDER BY + LIMIT: 3 highest-priced SKUs
SELECT sku_id, sku_name, category, unit_price_inr
FROM skus
ORDER BY unit_price_inr DESC
LIMIT 3;

-- (d) IN: SKUs in Sweets & Mithai or Pooja & Decor
SELECT sku_id, sku_name, category
FROM skus
WHERE category IN ('Sweets & Mithai', 'Pooja & Decor');

-- (e) BETWEEN: SKUs priced from 100 to 300 INR inclusive
SELECT sku_id, sku_name, unit_price_inr
FROM skus
WHERE unit_price_inr BETWEEN 100 AND 300;

-- (f) LIKE with %: SKUs whose name contains 'Box'
SELECT sku_id, sku_name, category
FROM skus
WHERE sku_name LIKE '%Box%';

-- (g) IS NULL: SKUs with no confirmed lead_time_days
SELECT sku_id, sku_name, category, lead_time_days
FROM skus
WHERE lead_time_days IS NULL;

-- (h) Alias and ROUND: SKU name, price, and 18% tax_amount
SELECT sku_name, unit_price_inr, ROUND(unit_price_inr * 0.18, 2) AS tax_amount
FROM skus;
