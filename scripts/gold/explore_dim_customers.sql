select * from silver.crm_cust_info;
select * from silver.erp_cust_az12;
select * from silver.erp_loc_a101;

-- joining the erp_cust_az12 and erp_loc_a101 tables on the crm_cust_info master table
select
	ci.cst_id,
    ci.cst_key,
    ci.cst_firstname,
    ci.cst_lastname,
    ci.cst_marital_status,
    ci.cst_gndr,
    ci.cst_create_date,
    -- picking the info needed from 2nd table
    ca.bdate,
    ca.gen,
    -- picking the data wanted from 2nd table
    la.cntry
from silver.crm_cust_info ci
left join silver.erp_cust_az12 ca
	on ci.cst_key = ca.cid
left join silver.erp_loc_a101 la
	on ci.cst_key = la.cid;

-- looking for duplicate values in the primary key
select cst_id, count(*) from(
select
	ci.cst_id,
    ci.cst_key,
    ci.cst_firstname,
    ci.cst_lastname,
    ci.cst_marital_status,
    ci.cst_create_date,
    -- picking the info needed from 2nd table
    ca.bdate,
    ca.gen,
    -- picking the data wanted from 2nd table
    la.cntry
from silver.crm_cust_info ci
left join silver.erp_cust_az12 ca
	on ci.cst_key = ca.cid
left join silver.erp_loc_a101 la
	on ci.cst_key = la.cid
)t group by cst_id 
having count(*) > 1;


-- we have 2 sources of gndr info, so I am to do data integration
-- choosing the source systemon the left as it is the master table
select distinct
    ci.cst_gndr,
    ca.gen
from silver.crm_cust_info ci
left join silver.erp_cust_az12 ca
	on ci.cst_key = ca.cid
left join silver.erp_loc_a101 la
	on ci.cst_key = la.cid
order by 1,2;

select distinct
    ci.cst_gndr,
    ca.gen,
    case
		when ci.cst_gndr != 'n/a' then ci.cst_gndr        -- CRM is the Master for gender info
			else coalesce(ca.gen, 'n/a')
		end as new_gen
from silver.crm_cust_info ci
left join silver.erp_cust_az12 ca
	on ci.cst_key = ca.cid
left join silver.erp_loc_a101 la
	on ci.cst_key = la.cid
order by 1,2;

-- reorganinzing/renaming the table 
select
	row_number() over (order by ci.cst_id) as customer_key,
	ci.cst_id as customer_id,
    ci.cst_key as customer_number,
    ci.cst_firstname as first_name,
    ci.cst_lastname as last_name,
    la.cntry as country,
    ci.cst_marital_status as marital_status,
    case
		when ci.cst_gndr != 'n/a' then ci.cst_gndr        -- CRM is the Master for gender info
		else coalesce(ca.gen, 'n/a')
	end as gender,
    ca.bdate as birthdate,
    ci.cst_create_date as create_date
from silver.crm_cust_info ci
left join silver.erp_cust_az12 ca
	on ci.cst_key = ca.cid
left join silver.erp_loc_a101 la
	on ci.cst_key = la.cid;