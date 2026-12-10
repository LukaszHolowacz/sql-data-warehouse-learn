/*
===============================================================================
Quality Checks: Silver Layer
===============================================================================
Use:
	Script will run data quality checks across all tables in the silver layer
	(duplicates, nulls, unwanted spaces, data standardization, and referential
	integrity).
Warning:
	Run this script after loading and transforming data into the silver layer.
	All queries are expected to return an empty result set.
===============================================================================
*/

-- ============================================================================
-- Checking: silver.crm_cust_info
-- ============================================================================

-- Check duplicates or nulls in cst_id column. It should give empty response.
SELECT
	cst_id,
	COUNT(*) AS cst_count
FROM silver.crm_cust_info
GROUP BY cst_id
HAVING COUNT(*) > 1
OR cst_id IS NULL;

-- Check duplicates or nulls in cst_key column. It should give empty response.
SELECT
	cst_key,
	COUNT(*) AS cst_count
FROM silver.crm_cust_info
GROUP BY cst_key
HAVING COUNT(*) > 1
OR cst_key IS NULL;

-- Check unwanted spaces. It should give empty response.
SELECT *
FROM silver.crm_cust_info
WHERE cst_key != TRIM(cst_key)
OR cst_firstname != TRIM(cst_firstname)
OR cst_lastname != TRIM(cst_lastname)
OR cst_marital_status != TRIM(cst_marital_status)
OR cst_gndr != TRIM(cst_gndr);

-- Data standardization and consistency for cst_gndr. It should give empty response.
SELECT DISTINCT cst_gndr
FROM silver.crm_cust_info
WHERE cst_gndr NOT IN ('Male', 'Female', 'Unknown');

-- Data standardization and consistency for cst_marital_status. It should give empty response.
SELECT DISTINCT cst_marital_status
FROM silver.crm_cust_info
WHERE cst_marital_status NOT IN ('Married', 'Single', 'Unknown');


-- ============================================================================
-- Checking: silver.crm_prd_info
-- ============================================================================

-- Check duplicates or nulls in prd_id column. It should give empty response.
SELECT 
	prd_id, 
	COUNT(*) AS prd_count
FROM silver.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) > 1
OR prd_id IS NULL;

-- Check unwanted spaces. It should give empty response.
SELECT *
FROM silver.crm_prd_info
WHERE prd_key != TRIM(prd_key)
OR prd_nm != TRIM(prd_nm)
OR prd_line != TRIM(prd_line);

-- Check nulls or negative numbers in prd_cost. It should give empty response.
SELECT prd_cost
FROM silver.crm_prd_info
WHERE prd_cost IS NULL
OR prd_cost < 0;

-- Data standardization and consistency for prd_line. It should give empty response.
SELECT DISTINCT prd_line
FROM silver.crm_prd_info
WHERE prd_line NOT IN ('Mountain', 'Road', 'Other Sales', 'Touring', 'Unknown');

-- Check invalid date orders (end date earlier than start date). It should give empty response.
SELECT 
	prd_key,
	prd_start_dt,
	prd_end_dt
FROM silver.crm_prd_info
WHERE prd_end_dt < prd_start_dt
OR prd_start_dt IS NULL;


-- ============================================================================
-- Checking: silver.crm_sales_details
-- ============================================================================

-- Check duplicates or nulls in sls_ord_num column. It should give empty response.
SELECT 
	sls_ord_num, 
	COUNT(*) AS sls_ord_count
FROM silver.crm_sales_details
GROUP BY sls_ord_num
HAVING COUNT(*) > 1
OR sls_ord_num IS NULL;

-- Check unwanted spaces. It should give empty response.
SELECT *
FROM silver.crm_sales_details
WHERE sls_ord_num != TRIM(sls_ord_num)
OR sls_prd_key != TRIM(sls_prd_key);

-- Check sls_prd_key referential integrity. It should give empty response.
SELECT sls_prd_key
FROM silver.crm_sales_details
WHERE sls_prd_key NOT IN (SELECT prd_key FROM silver.crm_prd_info);

-- Check sls_cust_id referential integrity. It should give empty response.
SELECT sls_cust_id
FROM silver.crm_sales_details
WHERE sls_cust_id NOT IN (SELECT cst_id FROM silver.crm_cust_info);

-- Check sls_sales, sls_quantity and sls_price quality. It should give empty response.
SELECT DISTINCT
	sls_sales,
	sls_quantity,
	sls_price
FROM silver.crm_sales_details
WHERE sls_sales != sls_quantity * sls_price
OR sls_sales IS NULL OR sls_quantity IS NULL OR sls_price IS NULL
OR sls_sales <= 0 OR sls_quantity <= 0 OR sls_price <= 0;


-- ============================================================================
-- Checking: silver.erp_cust_az12
-- ============================================================================

-- Check cid data quality (duplicates, nulls, unwanted spaces and bad prefixes). It should give empty response.
SELECT 
	cid,
	COUNT(*) AS cid_count
FROM silver.erp_cust_az12
GROUP BY cid
HAVING COUNT(*) > 1
OR cid LIKE 'NAS%'
OR cid != TRIM(cid)
OR cid IS NULL;

-- Check key integrity against crm_cust_info. It should give empty response.
SELECT cid
FROM silver.erp_cust_az12
WHERE cid NOT IN (SELECT DISTINCT cst_key FROM silver.crm_cust_info);

-- Check incorrect bdate values (future dates). It should give empty response.
SELECT DISTINCT bdate
FROM silver.erp_cust_az12
WHERE bdate > CURRENT_DATE;

-- Data standardization and consistency for gen. It should give empty response.
SELECT DISTINCT gen
FROM silver.erp_cust_az12
WHERE gen NOT IN ('Female', 'Male', 'Unknown');


-- ============================================================================
-- Checking: silver.erp_loc_a101
-- ============================================================================

-- Check cid integrity against crm_cust_info. It should give empty response.
SELECT *
FROM silver.erp_loc_a101
WHERE cid NOT IN (SELECT cst_key FROM silver.crm_cust_info);

-- Check cntry data quality (nulls and empty strings). It should give empty response.
SELECT DISTINCT cntry
FROM silver.erp_loc_a101
WHERE cntry IS NULL 
OR cntry = '';
