select * from bronze.crm_prd_info;

select count(*)
from bronze.crm_prd_info
group by prd_id
having count(*) > 1 or prd_id is null;

-- prd_key contains 2 different id's so I am using SUBSTRING() to extract specific parts of a strings value
-- substring() has 3 argurments,(column we extract from, the pos we extract, the length( how many characters we want to extract) 
select 
	prd_id,
    prd_key,
    substring(prd_key, 1, 5) as cat_id,
    prd_nm,
    prd_cost,
    prd_line,
    prd_start_dt,
    prd_end_dt
from bronze.crm_prd_info;

-- double checking if we can join the data together based off of the cat_id from the SUBSTRING()
select distinct id from bronze.erp_px_cat_g1v2;
-- notice the key erp has CO_RF while crm has CO-RF.... must change this to macth
-- we will use REPLACE()

-- check whether everything matches
select 
	prd_id,
    prd_key,
    replace(substring(prd_key, 1, 5), '-', '_') as cat_id,
    substring(prd_key, 7) as prd_key_clean,
    prd_nm,
    prd_cost,
    prd_line,
    prd_start_dt,
    prd_end_dt
from bronze.crm_prd_info
where substring(prd_key, 7) in (
select sls_prd_key from bronze.crm_sales_details);

-- Categories that don't exist in ERP
select distinct replace(substring(prd_key, 1, 5), '-', '_') as cat_id
from bronze.crm_prd_info
where replace(substring(prd_key, 1, 5), '-', '_')
      not in (select id from bronze.erp_px_cat_g1v2);

-- Products that never appear in sales
select count(*)
from bronze.crm_prd_info
where substring(prd_key, 7)
	not in (select sls_prd_key from bronze.crm_sales_details);

-- Known issue... 7 pedal products use category 'CO_PE' in the CRM, but the ERP
-- category table calls pedals 'CO_PD'. I kept as-is in silver to stay faithful
-- to the source. These products will have no category name in gold.
SELECT prd_key, prd_nm
FROM bronze.crm_prd_info
WHERE REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') = 'CO_PE';

-- Checking for unwanted spaces
select prd_nm
from bronze.crm_prd_info
where prd_nm != TRIM(prd_nm);

-- checking for nulls or negative numbers
select prd_cost
from bronze.crm_prd_info
where prd_cost < 0 or prd_cost is null;

select 
	prd_id,
    prd_key,
    replace(substring(prd_key, 1, 5), '-', '_') as cat_id,
    substring(prd_key, 7) as prd_key_clean,
    prd_nm,
    coalesce(prd_cost, 0) as prd_cost,
    prd_line,
    prd_start_dt,
    prd_end_dt
from bronze.crm_prd_info
where substring(prd_key, 7) in (
select sls_prd_key from bronze.crm_sales_details);

-- Data standardization & consistency
select distinct prd_line
from bronze.crm_prd_info;

-- code meanings are unknown so trying to compare with product names
select prd_line, prd_nm
from bronze.crm_prd_info
where prd_line = 'M'
limit 5;

-- the above syntax returned no values, so I am looking into the length of each row in each column
SELECT DISTINCT prd_line, LENGTH(prd_line) AS len
FROM bronze.crm_prd_info;

-- it looks like there may be a space associated with each letter as the length returned as 2
-- so, i am looking to trim the row and try again
select prd_line, prd_nm
from bronze.crm_prd_info
where trim(prd_line) = 'M'
limit 5;

SELECT prd_line, prd_nm
FROM bronze.crm_prd_info
WHERE TRIM(prd_line) = 'R'
LIMIT 5;

-- There is more than just 'Sport' names
SELECT prd_line, prd_nm
FROM bronze.crm_prd_info
WHERE TRIM(prd_line) = 'S'
LIMIT 20;

SELECT prd_line, prd_nm
FROM bronze.crm_prd_info
WHERE TRIM(prd_line) = 'T'
LIMIT 5;

select 
	prd_id,
    prd_key,
    replace(substring(prd_key, 1, 5), '-', '_') as cat_id,
    substring(prd_key, 7) as prd_key_clean,
    prd_nm,
    coalesce(prd_cost, 0) as prd_cost,
    case upper(trim(prd_line)) 
		when "M" then "Mountain"
        when "R" then "Road"
        when "S" then "Other Sales"
        when "T" then "Touring"
		else 'n/a'
	end as prd_line,
    prd_start_dt,
    prd_end_dt
from bronze.crm_prd_info
where substring(prd_key, 7) in (
select sls_prd_key from bronze.crm_sales_details);

-- checking for invalid date orders
select *
from bronze.crm_prd_info
where prd_end_dt < prd_start_dt;

-- noticed the dates are swapped... start date is later than the end date in the columns
-- fixing this I want to narrow down a few specific examples and perform a few ideas for the best solution

select
	prd_id,
	prd_key,
	prd_nm,
	prd_cost,
	prd_start_dt,
	prd_end_dt
from bronze.crm_prd_info
where prd_key in ('CL-JE-LJ-0192-L', 'CL-JE-LJ-0192-S');

select
	prd_key,
    prd_start_dt,
    prd_end_dt,
    lead(prd_start_dt) over (
		partition by prd_key
        order by prd_start_dt
	) -interval 1 day as prd_end_dt_new
from bronze.crm_prd_info
where prd_key in ('CL-JE-LJ-0192-L', 'CL-JE-LJ-0192-S');

-- realizd an error occured when running  -1 without an interval day and discovered
DESCRIBE bronze.crm_prd_info;
-- date columns are stored as text (varchar(50)) in bronze

select
	prd_id,
	replace(substring(prd_key, 1, 5), '-', '_') as cat_id,
	substring(prd_key, 7) as prd_key,
	trim(prd_nm) as prd_nm,
	coalesce(prd_cost, 0) as prd_cost,
	case upper(trim(prd_line)) 
		when "M" then "Mountain"
		when "R" then "Road"
		when "S" then "Other Sales"
		when "T" then "Touring"
		else 'n/a'
	end as prd_line,
	cast(prd_start_dt as date) as prd_start_dt,
	cast(
		lead(prd_start_dt) over (partition by prd_key order by prd_start_dt) - interval 1 day
	as date) as prd_end_dt
from bronze.crm_prd_info;




