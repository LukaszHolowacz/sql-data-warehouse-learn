/*
===============================================================================
Quality Checks: Gold Layer
===============================================================================
Use:
	Script will run data quality checks across all views in the gold layer
	(surrogate key uniqueness and referential integrity between fact and
	dimension views).
Warning:
	Run this script after creating gold layer views and loading silver data.
	All queries are expected to return an empty result set.
===============================================================================
*/

-- ============================================================================
-- Checking: gold.dim_customers
-- ============================================================================

-- Check duplicates in customer_key column. It should give empty response.
SELECT
    customer_key,
    COUNT(*) AS duplicate_count
FROM gold.dim_customers
GROUP BY customer_key
HAVING COUNT(*) > 1;


-- ============================================================================
-- Checking: gold.dim_products
-- ============================================================================

-- Check duplicates in product_key column. It should give empty response.
SELECT
    product_key,
    COUNT(*) AS duplicate_count
FROM gold.dim_products
GROUP BY product_key
HAVING COUNT(*) > 1;


-- ============================================================================
-- Checking: gold.fact_sales
-- ============================================================================

-- Check referential integrity between fact_sales and dimension views. It should give empty response.
SELECT *
FROM gold.fact_sales f
LEFT JOIN gold.dim_customers c
ON c.customer_key = f.customer_key
LEFT JOIN gold.dim_products p
ON p.product_key = f.product_key
WHERE p.product_key IS NULL OR c.customer_key IS NULL;
