select
	cid,
    cntry
from bronze.erp_loc_a101;

select * from silver.crm_cust_info;

-- checking if every cid has the dash or if only some do
select
	sum(cid like '%-%') as with_dash,
    sum(cid not like '%-%') as without_dash,
    count(*) as total
from bronze.erp_loc_a101;


-- grabbing the key from the loc table so it matches with the cust info table
select cid,
	replace(cid, '-', '') as cid_new
from bronze.erp_loc_a101
limit 10;

-- checking if the keys joined correctly
select
	replace(cid, '-', '') as cid_new
from bronze.erp_loc_a101 where replace(cid, '-', '') not in
(select cst_key from silver.crm_cust_info);

select count(*)
from (
	select replace(cid, '-', '') as cid_clean
    from bronze.erp_loc_a101
) as e
where not exists (
	select 1
    from silver.crm_cust_info as c
    where c.cst_key = e.cid_clean
);

select cntry
from bronze.erp_loc_a101;

-- checking country table 
select cntry
from bronze.erp_loc_a101;

-- finding the distinct values of each country 
select distinct cntry, length(cntry) as len
from bronze.erp_loc_a101
order by cntry;

-- Replacing the abbreviation values with full country name
select distinct
	cntry,
	case
		when upper(trim(cntry)) in ('US', 'USA') then 'United States'
        when upper(trim(cntry)) = 'DE' then 'Germany'
        when trim(cntry) = '' or cntry is null then 'n/a'
        else trim(cntry)
	end as new_cntry
from bronze.erp_loc_a101;


-- FINAL COPY of the soon to be updated table to insert into silver
select
	replace(cid, '-', '') as cid,
    case
		when upper(trim(cntry)) in ('US', 'USA') then 'United States'
        when upper(trim(cntry)) = 'DE' then 'Germany'
        when trim(cntry) = '' or cntry is null then 'n/a'
        else trim(cntry)
	end as cntry
from bronze.erp_loc_a101;






