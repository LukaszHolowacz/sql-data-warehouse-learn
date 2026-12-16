/*
===============================================================================
Creating gold layer views
===============================================================================
Use:
	Script will create all necessary dimension and fact views in gold layer.
Warning:
	Run this script after initializing and loading silver layer tables first.
===============================================================================
*/

-- Making sure to remove views before creating them
DROP VIEW IF EXISTS gold.fact_sales;
DROP VIEW IF EXISTS gold.dim_customers;
DROP VIEW IF EXISTS gold.dim_products;

-- ============================================================================
-- Creating customers dimension
-- ============================================================================
CREATE VIEW gold.dim_customers AS
(
SELECT 
	ROW_NUMBER() OVER(ORDER BY ci.cst_id) customer_key, -- Generate surrogate key
	ci.cst_id AS customer_id,
	ci.cst_key AS customer_number,
	ci.cst_firstname AS first_name,
	ci.cst_lastname AS last_name,
	la.cntry AS country,
	ci.cst_marital_status AS marital_status,
	CASE 
		WHEN ci.cst_gndr != 'Unknown' THEN ci.cst_gndr
		ELSE COALESCE(ca.gen, 'Unknown')
	END AS gender, -- Choosing one gender and removing nulls
	ca.bdate AS birth_date
FROM silver.crm_cust_info ci
LEFT JOIN silver.erp_cust_az12 ca 
ON ci.cst_key = ca.cid -- Join customer demographic data from ERP
LEFT JOIN silver.erp_loc_a101 la
ON ci.cst_key = la.cid -- Join customer location data from ERP
);

-- ============================================================================
-- Creating products dimension
-- ============================================================================
CREATE VIEW gold.dim_products AS (
SELECT DISTINCT
	ROW_NUMBER() OVER(ORDER BY pi.prd_start_dt, pi.prd_key) AS product_key, -- Generate surrogate key
	pi.prd_id AS product_id,
	pi.prd_key AS product_number,
	pi.prd_nm AS product_name,
	pi.prd_cat_id AS category_id,
	pc.cat AS category,
	pc.subcat AS subcategory,
	pc.maintenance,
	pi.prd_cost AS cost,
	pi.prd_line AS product_line,
	pi.prd_start_dt AS start_date
FROM silver.crm_prd_info pi
LEFT JOIN silver.erp_px_cat_g1v2 pc
ON pi.prd_cat_id = pc.id -- Join product category details from ERP
WHERE prd_end_dt IS NULL -- Filter out all historical data
);

-- ============================================================================
-- Creating sales fact view
-- ============================================================================
CREATE VIEW gold.fact_sales AS (
SELECT 
	sd.sls_ord_num AS order_number,
	pr.product_key,
	cs.customer_key,
	sd.sls_order_dt AS order_date,
	sd.sls_ship_dt AS shipping_date,
	sd.sls_due_dt AS due_date,
	sd.sls_sales AS amount,
	sd.sls_quantity AS quantity,
	sd.sls_price AS price
FROM silver.crm_sales_details sd
LEFT JOIN gold.dim_products pr
ON pr.product_number = sd.sls_prd_key -- Lookup product surrogate key
LEFT JOIN gold.dim_customers cs
ON cs.customer_id = sd.sls_cust_id -- Lookup customer surrogate key
);
