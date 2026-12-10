SELECT *
FROM bronze.crm_sales_details;
-- checking for extra spaces
SELECT *
FROM bronze.crm_sales_details
where sls_ord_num != trim(sls_ord_num);

SELECT *
FROM bronze.crm_sales_details;

select * from silver.crm_cust_info;

-- checking to make sure all of the product keys from bronze db sales_details can be used and connect with 
-- the silver db prd_info. If they are not in the are not in silver already we can use them to connect with prd_info

select count(*)
from bronze.crm_sales_details as s
where not exists (
    select 1
    from silver.crm_prd_info as p
    where p.prd_key = s.sls_prd_key
);

-- now checking cust_id in the silver
select count(*)
from bronze.crm_sales_details as s
where not exists(
	select 1
    from silver.crm_cust_info as c
    where c.cst_id = s.sls_cust_id
);

-- checking the dates we can see they are integers, and we must fix
SELECT *
FROM bronze.crm_sales_details;

-- checking for invalid dates
select sls_order_dt
from bronze.crm_sales_details
where sls_order_dt  <0; -- no negaitve values


select sls_order_dt
from bronze.crm_sales_details
where sls_order_dt <=0; -- many 0 values, let's repolace with null

-- replaced 0 values with null, also making sure there a no dates that wouldn't make sense
select nullif(sls_order_dt, 0) sls_order_dt
from bronze.crm_sales_details
where sls_order_dt <=0 
	or length(sls_order_dt) != 8
	or sls_order_dt > 20400101
	or sls_order_dt < 19000101;
    
-- doing the same with the other date columns ...
select nullif(sls_ship_dt, 0) sls_ship_dt
from bronze.crm_sales_details
where sls_ship_dt <=0 
	or length(sls_ship_dt) != 8
	or sls_ship_dt > 20400101
	or sls_ship_dt < 19000101;
    
select nullif(sls_due_dt, 0) sls_due_dt
from bronze.crm_sales_details
where sls_due_dt <=0 
	or length(sls_due_dt) != 8
	or sls_due_dt > 20400101
	or sls_due_dt < 19000101;


select nullif(sls_order_dt, 0) sls_order_dt
from bronze.crm_sales_details;

select
	sls_ord_num,
    sls_prd_key,
    sls_cust_id,
    case
		when sls_order_dt = 0 or length(sls_order_dt) != 8 then null
		else str_to_date(sls_order_dt, '%Y%m%d')
	end as sls_order_dt,
    case
		when sls_ship_dt = 0 or length(sls_ship_dt) != 8 then null
		else str_to_date(sls_ship_dt, '%Y%m%d')
	end as sls_ship_dt,
    case
		when sls_due_dt = 0 or length(sls_due_dt) != 8 then null
		else str_to_date(sls_due_dt, '%Y%m%d')
	end as sls_due_dt,
    sls_sales,
    sls_quantity,
    sls_price
from bronze.crm_sales_details;

-- now tryng to check if these dates are in a sensible order, returning no rows means no rows are breaking
select *
from bronze.crm_sales_details
where sls_order_dt > sls_ship_dt
	or sls_order_dt > sls_due_dt;


-- checking data consistency between sales quantity and price
-- sales = quanitity * price
-- values should not be zero, negative, or null
select distinct
	sls_sales, sls_quantity, sls_price
from bronze.crm_sales_details
where sls_sales != sls_quantity * sls_price
	or sls_sales is null or sls_quantity is null or sls_price is null
	or sls_sales <= 0 or sls_quantity <= 0 or sls_price <= 0
order by sls_sales, sls_quantity, sls_price;

-- 33 rows of incomplete information i need to fix 

select distinct
	sls_sales as old_sls_sales,
    sls_quantity,
    sls_price as old_sls_price,
    case 
		when sls_sales is null or sls_sales <= 0 or sls_sales != sls_quantity * abs(sls_price)
			then sls_quantity * abs(sls_price)
		else sls_sales
    end as sls_sales,
    case 
		when sls_price is null or sls_price <= 0
			then sls_sales / nullif(sls_quantity, 0)
		else sls_price
	end as sls_price
from bronze.crm_sales_details;

select
	sls_ord_num,
    sls_prd_key,
    sls_cust_id,
    case
		when sls_order_dt = 0 or length(sls_order_dt) != 8 then null
		else str_to_date(sls_order_dt, '%Y%m%d')
	end as sls_order_dt,
    case
		when sls_ship_dt = 0 or length(sls_ship_dt) != 8 then null
		else str_to_date(sls_ship_dt, '%Y%m%d')
	end as sls_ship_dt,
    case
		when sls_due_dt = 0 or length(sls_due_dt) != 8 then null
		else str_to_date(sls_due_dt, '%Y%m%d')
	end as sls_due_dt,
    sls_quantity,
    case 
		when sls_sales is null or sls_sales <= 0 or sls_sales != sls_quantity * abs(sls_price)
			then sls_quantity * abs(sls_price)
		else sls_sales
    end as sls_sales,
    case 
		when sls_price is null or sls_price <= 0
			then sls_sales / nullif(sls_quantity, 0)
		else sls_price
	end as sls_price
from bronze.crm_sales_details;

-- double checking if the rules are working now 

select * from(
select
	sls_ord_num,
    sls_prd_key,
    sls_cust_id,
    case
		when sls_order_dt = 0 or length(sls_order_dt) != 8 then null
		else str_to_date(sls_order_dt, '%Y%m%d')
	end as sls_order_dt,
    case
		when sls_ship_dt = 0 or length(sls_ship_dt) != 8 then null
		else str_to_date(sls_ship_dt, '%Y%m%d')
	end as sls_ship_dt,
    case
		when sls_due_dt = 0 or length(sls_due_dt) != 8 then null
		else str_to_date(sls_due_dt, '%Y%m%d')
	end as sls_due_dt,
    sls_quantity,
    case 
		when sls_sales is null or sls_sales <= 0 or sls_sales != sls_quantity * abs(sls_price)
			then sls_quantity * abs(sls_price)
		else sls_sales
    end as sls_sales,
    case 
		when sls_price is null or sls_price <= 0
			then sls_sales / nullif(sls_quantity, 0)
		else sls_price
	end as sls_price
from bronze.crm_sales_details
) as fixed
where sls_sales != sls_quantity * sls_price
   or sls_sales is null or sls_quantity is null or sls_price is null
   or sls_sales <= 0 or sls_quantity <= 0 or sls_price <= 0;
    