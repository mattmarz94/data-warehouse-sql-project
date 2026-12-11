/*
Quality Checks: Silver Layer

Purpose:
    Verifies that every silver table is clean after a load.
    Each check states what a pass looks like. Most checks search
    for rows that break a rule, so "expect no rows" or "expect 0"
    means the rule holds.

How to use:
    Run after scripts/silver/load_silver.sql.
    Investigate any check that does not return its expected result.
*/

-- silver.crm_cust_info

-- Row count. Expect 18,484.
select count(*) from silver.crm_cust_info;

-- Duplicate or missing customer IDs. Expect no rows.
select cst_id, count(*)
from silver.crm_cust_info
group by cst_id
having count(*) > 1 or cst_id is null;

-- Extra spaces in names. Expect no rows.
select cst_firstname, cst_lastname
from silver.crm_cust_info
where cst_firstname != trim(cst_firstname)
   or cst_lastname  != trim(cst_lastname);

-- Gender values. Expect only Female, Male, n/a.
select distinct cst_gndr from silver.crm_cust_info;

-- Marital status values. Expect only Single, Married, n/a.
select distinct cst_marital_status from silver.crm_cust_info;

-- silver.crm_prd_info

-- Row count. Expect 397.
select count(*) from silver.crm_prd_info;

-- Duplicate or missing product IDs. Expect no rows.
select prd_id, count(*)
from silver.crm_prd_info
group by prd_id
having count(*) > 1 or prd_id is null;

-- Extra spaces in product names. Expect no rows.
select prd_nm
from silver.crm_prd_info
where prd_nm != trim(prd_nm);

-- Missing or negative costs. Expect no rows.
select *
from silver.crm_prd_info
where prd_cost is null or prd_cost < 0;

-- Product line values. Expect only Mountain, Road, Other Sales, Touring, n/a.
select distinct prd_line from silver.crm_prd_info;

-- End date before start date. Expect no rows.
select *
from silver.crm_prd_info
where prd_end_dt < prd_start_dt;

-- Products whose category is missing from silver categories.
select distinct p.cat_id
from silver.crm_prd_info as p
where not exists (
    select 1 from silver.erp_px_cat_g1v2 as c where c.id = p.cat_id
);


-- silver.crm_sales_details

-- Row count. Expect 60,398 (same as bronze, no rows removed).
select count(*) from silver.crm_sales_details;

-- Sales whose product is missing from silver products. Expect 0.
select count(*)
from silver.crm_sales_details as s
where not exists (
    select 1 from silver.crm_prd_info as p where p.prd_key = s.sls_prd_key
);

-- Sales whose customer is missing from silver customers. Expect 0.
select count(*)
from silver.crm_sales_details as s
where not exists (
    select 1 from silver.crm_cust_info as c where c.cst_id = s.sls_cust_id
);

-- Order date after ship or due date. Expect no rows.
select *
from silver.crm_sales_details
where sls_order_dt > sls_ship_dt
   or sls_order_dt > sls_due_dt;

-- Business rule: sales = quantity * price, with no missing, zero
-- or negative values. Expect no rows.
select sls_sales, sls_quantity, sls_price
from silver.crm_sales_details
where sls_sales != sls_quantity * sls_price
   or sls_sales is null or sls_quantity is null or sls_price is null
   or sls_sales <= 0 or sls_quantity <= 0 or sls_price <= 0;


-- silver.erp_cust_az12

-- Row count. Expect 18,484.
select count(*) from silver.erp_cust_az12;

-- Keys missing from silver customers. Expect 0.
select count(*)
from silver.erp_cust_az12 as e
where not exists (
    select 1 from silver.crm_cust_info as c where c.cst_key = e.cid
);

-- Future birthdates. Expect 0.
select count(*)
from silver.erp_cust_az12
where bdate > curdate();

-- Gender values. Expect only Female, Male, n/a.
select distinct gen from silver.erp_cust_az12;


-- silver.erp_loc_a101

-- Row count. Expect 18,484.
select count(*) from silver.erp_loc_a101;

-- Keys missing from silver customers. Expect 0.
select count(*)
from silver.erp_loc_a101 as l
where not exists (
    select 1 from silver.crm_cust_info as c where c.cst_key = l.cid
);

-- Country values. Expect only full country names and n/a.
select distinct cntry
from silver.erp_loc_a101
order by cntry;

-- silver.erp_px_cat_g1v2

-- Row count. Expect 37.
select count(*) from silver.erp_px_cat_g1v2;

-- Duplicate or missing category IDs. Expect no rows.
select id, count(*)
from silver.erp_px_cat_g1v2
group by id
having count(*) > 1 or id is null;

-- Extra spaces. Expect no rows.
select *
from silver.erp_px_cat_g1v2
where cat != trim(cat)
   or subcat != trim(subcat)
   or maintenance != trim(maintenance);
   