/*
===============================================================================
Cleaning all data from bronze layer and loading into silver layer.
===============================================================================
Use:
	Script will clean all data from bronze layer and load into silver layer.
Warning:
  Run this script after initializing silver layer tables first.
===============================================================================
*/

CREATE OR REPLACE PROCEDURE silver.load_silver_data()
LANGUAGE plpgsql
AS $$
--Declaring variables
DECLARE
    start_time TIMESTAMP;
	silver_layer_start_time TIMESTAMP;
BEGIN
	--start timer.
	silver_layer_start_time := clock_timestamp();
	RAISE NOTICE '=============================================================';
	RAISE NOTICE 'Loading silver layer data';
	RAISE NOTICE '=============================================================';
	RAISE NOTICE '';

	RAISE NOTICE '-------------------------------------------------------------';
	RAISE NOTICE 'Cleaning data from bronze layer and loading silver CRM tables';
	RAISE NOTICE '-------------------------------------------------------------';
	RAISE NOTICE '';

	--Starting timer to get exact query execution time
	start_time := clock_timestamp();
	RAISE NOTICE '----------------------silver.crm_cust_info table----------------------';
	-- Making sure that silver.crm_cust_info table is empty before inserting new data
	RAISE NOTICE 'Truncating silver.crm_cust_info table';
	TRUNCATE TABLE silver.crm_cust_info;
	--Insert cleaned data into silver.crm_cust_info table from bronze.crm_cust_info table
	RAISE NOTICE 'Inserting cleaned data into silver.crm_cust_info table';
	INSERT INTO silver.crm_cust_info(
		cst_id,
		cst_key,
		cst_firstname,
		cst_lastname,
		cst_marital_status,
		cst_gndr,
		cst_create_date
	) (
		SELECT 
			cst_id,
			cst_key,
			TRIM(cst_firstname) cst_firstname,
			TRIM(cst_lastname) cst_lastname,
			CASE cst_marital_status
				WHEN UPPER(TRIM('S')) THEN 'Single'
				WHEN UPPER(TRIM('M')) THEN 'Married'
				ELSE 'Unknown'
			END cst_marital_staus, -- Normalize marital status to readable format.
			CASE cst_gndr
				WHEN UPPER(TRIM('M')) THEN 'Male'
				WHEN UPPER(TRIM('F')) THEN 'Female'
				ELSE 'Unknown'
			END cst_gndr, -- Normalize gender to readable format.
			cst_create_date
		FROM (
			SELECT 
				*,
				ROW_NUMBER() OVER(PARTITION BY cst_id ORDER BY cst_create_date DESC) cst_row_nbr
			FROM bronze.crm_cust_info 
			WHERE cst_id IS NOT NULL -- Remove rows with null customer id
		)
		WHERE cst_row_nbr = 1 -- Select most recent record per customer
	);
	--Printing execution time
	RAISE NOTICE 'Querying time: %s', EXTRACT(EPOCH FROM (clock_timestamp() - start_time));
	RAISE NOTICE '';


	--Starting timer to get exact query execution time
	start_time := clock_timestamp();
	RAISE NOTICE '----------------------silver.crm_prd_info table----------------------';
	-- Making sure that silver.crm_prd_info table is empty before inserting new data
	RAISE NOTICE 'Truncating silver.crm_prd_info table';
	TRUNCATE TABLE silver.crm_prd_info;
	-- Inserting cleaned data into silver.crm_prd_info table from bronze.crm_prd_info table.
	RAISE NOTICE 'Inserting cleaned data into silver.crm_prd_info table';
	INSERT INTO silver.crm_prd_info (
		prd_id,
		prd_cat_id,
		prd_key,
		prd_nm,
		prd_cost,
		prd_line,
		prd_start_dt,
		prd_end_dt
	) (
		SELECT 
			prd_id, 
			REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') prd_cat_id, --Spliting first 5 characters from prd_key to get category id
			REPLACE(SUBSTRING(prd_key, 7, LENGTH(prd_key)), '_', '-') prd_key, --Spliting all characters after 7th including to get product key.
			TRIM(prd_nm) prd_nm, --Removing unnecessary white spaces 
			CASE
				WHEN prd_cost IS NULL THEN 0
				ELSE prd_cost
			END prd_cost,
			CASE UPPER(TRIM(prd_line))
				WHEN 'M' THEN 'Mountain'
				WHEN 'R' THEN 'Road'
				WHEN 'S' THEN 'Other Sales'
				WHEN 'T' THEN 'Touring'
				ELSE 'Unknown'
			END prd_line, --Changing abbreviations to readable format
			CAST(prd_start_dt AS DATE) prd_start_dt, --Removing timestamp because it isn't provided
			CAST(
				(LEAD(prd_start_dt) OVER(PARTITION BY prd_key ORDER BY prd_start_dt)) - INTERVAL '1 DAY'
				AS DATE
			) prd_end_dt --If product have historical price it will take next start date substract 1 day and make it new end date.
		FROM bronze.crm_prd_info
	);
	--Printing execution time
	RAISE NOTICE 'Querying time: %s', EXTRACT(EPOCH FROM (clock_timestamp() - start_time));
	RAISE NOTICE '';


	--Starting timer to get exact query execution time
	RAISE NOTICE '----------------------silver.crm_sales_details table----------------------';
	start_time := clock_timestamp();
	-- Making sure that silver.crm_sales_details table is empty before inserting new data
	RAISE NOTICE 'Truncating silver.crm_sales_details table';
	TRUNCATE TABLE silver.crm_sales_details;
	-- Inserting cleaned data into silver.crm_sales_details table from bronze.crm_sales_details table.
	RAISE NOTICE 'Inserting cleaned data into silver.crm_sales_details table';
	INSERT INTO silver.crm_sales_details (
		sls_ord_num,
		sls_prd_key,	
		sls_cust_id, 
		sls_order_dt,
		sls_ship_dt,
		sls_due_dt,
		sls_sales,
		sls_quantity,
		sls_price
	) (
		SELECT 
			sls_ord_num,
			sls_prd_key,	
			sls_cust_id, 
			CASE 
				WHEN sls_order_dt = 0 OR LENGTH(CAST(sls_order_dt AS VARCHAR)) != 8 THEN NULL
				ELSE CAST(CAST(sls_order_dt AS VARCHAR) AS DATE)
			END sls_order_dt, -- Remove rows with incorrect data and change data type 
			CASE 
				WHEN sls_ship_dt = 0 OR LENGTH(CAST(sls_ship_dt AS VARCHAR)) != 8 THEN NULL
				ELSE CAST(CAST(sls_ship_dt AS VARCHAR) AS DATE)
			END sls_ship_dt, -- Remove rows with incorrect data and change data type
			CASE 
				WHEN sls_due_dt = 0 OR LENGTH(CAST(sls_due_dt AS VARCHAR)) != 8 THEN NULL
				ELSE CAST(CAST(sls_due_dt AS VARCHAR) AS DATE)
			END sls_due_dt, -- Remove rows with incorrect data and change data type
			CASE 
				WHEN sls_sales <= 0 
					OR sls_sales IS NULL 
					OR sls_sales != sls_quantity * sls_price 
				THEN sls_quantity * ABS(sls_price)
				ELSE sls_sales
			END sls_sales, -- Correct sales data
			sls_quantity,
			CASE 
				WHEN sls_price = 0 OR sls_price IS NULL THEN sls_sales / sls_quantity 
				WHEN sls_price < 0 THEN ABS(sls_price)
				ELSE sls_price
			END sls_price  -- Correct price data
		FROM bronze.crm_sales_details
	);
	--Printing execution time
	RAISE NOTICE 'Querying time: %s', EXTRACT(EPOCH FROM (clock_timestamp() - start_time));
	RAISE NOTICE '';


	--Starting timer to get exact query execution time
	RAISE NOTICE '----------------------silver.erp_cust_az12 table----------------------';
	start_time := clock_timestamp();
	-- Making sure that silver.erp_cust_az12 table is empty before inserting new data
	RAISE NOTICE 'Truncating silver.erp_cust_az12 table';
	TRUNCATE TABLE silver.erp_cust_az12;
	-- Inserting cleaned data into silver.erp_cust_az12 table from bronze.erp_cust_az12 table
	RAISE NOTICE 'Inserting cleaned data into silver.erp_cust_az12 table';
	INSERT INTO silver.erp_cust_az12 (
		cid,
		bdate,
		gen
	) (
		SELECT 
			CASE 
				WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid, 4, LENGTH(cid))
				ELSE cid
			END cid,
			CASE 
				WHEN bdate > CURRENT_DATE THEN NULL
				ELSE bdate
			END bdate,
			CASE 
				WHEN UPPER(TRIM(gen)) IN ('F', 'FEMALE') THEN 'Female'
				WHEN UPPER(TRIM(gen)) IN ('M', 'MALE') THEN 'Male'
				ELSE 'Unknown'
			END gen
		FROM bronze.erp_cust_az12
	);
	--Printing execution time
	RAISE NOTICE 'Querying time: %s', EXTRACT(EPOCH FROM (clock_timestamp() - start_time));
	RAISE NOTICE '';


	--Starting timer to get exact query execution time
	RAISE NOTICE '----------------------silver.erp_loc_a101 table----------------------';
	start_time := clock_timestamp();
	
	-- Making sure that silver.erp_loc_a101 table is empty before inserting new data
	RAISE NOTICE 'Truncating silver.erp_loc_a101 table';
	TRUNCATE TABLE silver.erp_loc_a101;
	-- Inserting cleaned data into silver.erp_loc_a101 table from bronze.erp_loc_a101 table
	RAISE NOTICE 'Inserting cleaned data into silver.erp_loc_a101 table';
	INSERT INTO silver.erp_loc_a101 (
		cid,
		cntry
	) (
		SELECT
			REPLACE(TRIM(cid), '-', '') cid,
			CASE 
				WHEN TRIM(cntry) = 'DE' THEN 'Germany'
				WHEN TRIM(cntry) IN ('US', 'USA') THEN 'United States'
				WHEN TRIM(cntry) = 'UK' THEN 'United Kingdom'
				WHEN cntry IS NULL OR TRIM(cntry) = '' THEN 'Unknown'
				ELSE TRIM(cntry)
			END cntry
		FROM bronze.erp_loc_a101
	);
	--Printing execution time
	RAISE NOTICE 'Querying time: %s', EXTRACT(EPOCH FROM (clock_timestamp() - start_time));
	RAISE NOTICE '';


	--Starting timer to get exact query execution time
	RAISE NOTICE '----------------------silver.erp_px_cat_g1v2 table----------------------';
	start_time := clock_timestamp();
	-- Making sure that silver.erp_px_cat_g1v2 table is empty before inserting new data
	RAISE NOTICE 'Truncating silver.erp_px_cat_g1v2 table';
	TRUNCATE TABLE silver.erp_px_cat_g1v2;
	-- Inserting cleaned data into silver.erp_px_cat_g1v2 table from bronze.erp_px_cat_g1v2 table
	RAISE NOTICE 'Inserting cleaned data into silver.erp_px_cat_g1v2 table';
	INSERT INTO silver.erp_px_cat_g1v2 (
		id, 
		cat, 
		subcat, 
		maintenance
	) (
		SELECT 
			id, 
			cat, 
			subcat, 
			maintenance
		FROM bronze.erp_px_cat_g1v2
	);
	--Printing execution time
	RAISE NOTICE 'Querying time: %s', EXTRACT(EPOCH FROM (clock_timestamp() - start_time));
	RAISE NOTICE '';


	-- End timer and print execution time
	RAISE NOTICE 'Whole procedure execution time: %s', EXTRACT(EPOCH FROM (clock_timestamp() - silver_layer_start_time));

	--Errors Management
EXCEPTION
	WHEN OTHERS THEN
		RAISE NOTICE '=================================================';
		RAISE NOTICE 'ERROR OCCURED DURING LOADING DATA TO SILVER LAYER';
		RAISE NOTICE 'Error Message: %', SQLERRM;
		RAISE NOTICE 'Error Code (SQLSTATE): %', SQLSTATE;
		RAISE NOTICE '=================================================';
		RAISE; 
END;
$$;

CALL silver.load_silver_data();
