select * from silver.erp_px_cat_g1v2;

select * from silver.crm_prd_info; -- master table

select 
	pn.prd_id,
    pn.cat_id,
    pn.prd_key,
    pn.prd_nm,
    pn.prd_cost,
    pn.prd_line,
    pn.prd_start_dt,
	pn.prd_end_dt
from silver.crm_prd_info pn;

-- filtering out historical data, any data with null in the end_date is current info
select 
	pn.prd_id,
    pn.cat_id,
    pn.prd_key,
    pn.prd_nm,
    pn.prd_cost,
    pn.prd_line,
    pn.prd_start_dt,
    pn.prd_end_dt
from silver.crm_prd_info pn
where prd_end_dt is null;

-- joining tables together
select 
	pn.prd_id,
    pn.cat_id,
    pn.prd_key,
    pn.prd_nm,
    pn.prd_cost,
    pn.prd_line,
    pn.prd_start_dt,
    -- joining second tables
    pc.cat,
    pc.subcat,
    pc.maintenance
from silver.crm_prd_info pn
left join silver.erp_px_cat_g1v2 pc
	on pn.cat_id = pc.id
where prd_end_dt is null;

-- checking quailty/uniquenss of the results
select prd_key, count(*) from(
select 
	pn.prd_id,
    pn.cat_id,
    pn.prd_key,
    pn.prd_nm,
    pn.prd_cost,
    pn.prd_line,
    pn.prd_start_dt,
    -- joining second tables
    pc.cat,
    pc.subcat,
    pc.maintenance
from silver.crm_prd_info pn
left join silver.erp_px_cat_g1v2 pc
	on pn.cat_id = pc.id
where prd_end_dt is null
)t group by prd_key
having count(*) > 1;

-- checking for null values
select pn.prd_key, pn.prd_nm, pc.cat
from silver.crm_prd_info pn
left join silver.erp_px_cat_g1v2 pc on pn.cat_id = pc.id
where pn.prd_end_dt is null and pc.id is null;

-- checking that every sale links to a current product, since gold keeps only
-- current versions. Silver rebuilt end dates with lead(), so each prd_key's
-- newest version has a null end date. Expect 0.
select count(*)
from silver.crm_sales_details s
where not exists (
    select 1 from silver.crm_prd_info p
    where p.prd_key = s.sls_prd_key and p.prd_end_dt is null
);

-- grouping relevant info together and rename columns and adding surrogate key
select
	row_number() over (order by pn.prd_start_dt, pn.prd_key) as product_key,
	pn.prd_id as product_id,
    pn.prd_key as product_number,
    pn.prd_nm as product_name,
    pn.cat_id as category_id,
    coalesce(pc.cat, 'n/a') as category,      -- 7 CO_PE pedal products have no ERP category
    coalesce(pc.subcat, 'n/a') as subcategory,
    coalesce(pc.maintenance, 'n/a') as maintenance, 
    pn.prd_cost as cost,
    pn.prd_line as product_line,
    pn.prd_start_dt as start_date
from silver.crm_prd_info pn
left join silver.erp_px_cat_g1v2 pc
	on pn.cat_id = pc.id
where prd_end_dt is null;




