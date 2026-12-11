/************************************************
	    Data Standardization and Consistency
*************************************************/
-- quick check to make sure silver was loaded correctly
-- row count
select count(*) from silver.crm_prd_info;

-- the dates end before the next one begins
select * from silver.crm_prd_info where prd_end_dt < prd_start_dt;

-- the costs are not negative or missing
select * from silver.crm_prd_info where prd_cost is null or prd_cost <0;

-- product line names
select distinct prd_line from silver.crm_prd_info;

-- categories missing from erp 
select distinct cat_id from silver.crm_prd_info
where cat_id not in (select id from bronze.erp_px_cat_g1v2);

-- After running the inserts for the silver table customer details...
-- I am checking the health of the table making sure the dates are correct
select *
from silver.crm_sales_details;

select *
from silver.crm_sales_details
where sls_order_dt > sls_ship_dt
	or sls_order_dt > sls_due_dt;

-- Follwing the business rules, no nulls missing values negatives etc...
SELECT * FROM silver.crm_sales_details
WHERE sls_sales != sls_quantity * sls_price
   OR sls_sales IS NULL OR sls_quantity IS NULL OR sls_price IS NULL
   OR sls_sales <= 0 OR sls_quantity <= 0 OR sls_price <= 0;

-- Date order
SELECT * FROM silver.crm_sales_details
WHERE sls_order_dt > sls_ship_dt OR sls_order_dt > sls_due_dt;


-- checking the table of erp_cust_az12 making sure every update is correct and nothing broke
select *
from silver.erp_cust_az12;

-- expect 18,484
select count(*)
from silver.erp_cust_az12;

-- expect only Female, Male, n/a
select distinct gen
from silver.erp_cust_az12;

-- expect 0
select count(*)
from silver.erp_cust_az12
where bdate > curdate();
   
-- quality check for the erp_loc_a101 table
select distinct cntry
from silver.erp_loc_a101
order by cntry;
-- final check of the table ids cntry and metadata info
select * 
from silver.erp_loc_a101
   
   
   
   
   
   
   
   
   
   