select * from bronze.erp_cust_az12;

select cid from bronze.erp_cust_az12 limit 10;
select cst_key from silver.crm_cust_info limit 10;

select * from bronze.erp_cust_az12
where cid like '%AW00011000%';

select
	sum(cid like 'NAS%') as with_nas,
    sum(cid not like 'NAS%') as without_nas,
    count(*) as total
from bronze.erp_cust_az12;

select substring(cid, 1, 3) = 'NAS' from bronze.erp_cust_az12;

select
	cid,
	case
		when cid like 'NAS%' then substring(cid, 4, length(cid))
		else cid
	end as cid_clean
from bronze.erp_cust_az12
where case when cid like 'NAS%' then substring(cid, 4, length(cid))
	else cid
end not in (select distinct cst_key from silver.crm_cust_info);

select count(*) from silver.crm_cust_info where cst_key is null;

select
	case
		when cid like 'NAS%' then substring(cid,4, length(cid))
        else cid
	end as cid,
	bdate,
    gen
from bronze.erp_cust_az12;

-- checking date range for customers' bdays which may not make sense
select distinct bdate
from bronze.erp_cust_az12
where bdate < '1924-01-01' or bdate > curdate();

select
    sum(bdate > curdate())     as future_dates,
    sum(bdate < '1924-01-01')  as over_100_years_old,
    count(*)                   as total
from bronze.erp_cust_az12;

-- replacing dates with null values
select
	case
		when cid like 'NAS%' then substring(cid, 4,length(cid))
		else cid
	end as cid,
	case
		when bdate > curdate() then null
		else bdate
	end as bdate,
    gen
from bronze.erp_cust_az12;

-- now checking all possible values inside of the gender column
select distinct gen from bronze.erp_cust_az12;

select distinct gen, length(gen) as len
from bronze.erp_cust_az12;

-- fixing the f/m columns to Male / Female making sure they all follow the same format
select distinct
	gen,
    case
		when upper(trim(gen)) in ('F', "FEMALE") then 'Female'
        when upper(trim(gen)) in ("M", "MALE") then "Male"
		else 'n/a'
	end as new_gen
from bronze.erp_cust_az12;

-- using hex() to show each characters code making sure there was nothing missed
select distinct
    gen,
    hex(gen) as gen_hex,
    case
        when upper(trim(gen)) in ('F', 'FEMALE') then 'Female'
        when upper(trim(gen)) in ('M', 'MALE')   then 'Male'
        else 'n/a'
    end as gen_mapped
from bronze.erp_cust_az12;

-- testing the update on all of the silver columns 
select
	case
		when cid like 'NAS%' then substring(cid, 4,length(cid))
		else cid
	end as cid,
	case
		when bdate > curdate() then null
		else bdate
	end as bdate,
    case
		when upper(trim(gen)) in ('F', 'FEMALE') then 'Female'
		when upper(trim(gen)) in ('M', 'MALE')   then 'Male'
		else 'n/a'
	end as gen
from bronze.erp_cust_az12;


