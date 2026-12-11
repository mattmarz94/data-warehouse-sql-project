select *
from(
	select *,
			-- The inner query (in parentheses) numbers every customer's rows.
			row_number() over ( 
			partition by cst_id
			order by cst_create_date desc
		) as flag_last
	from bronze.crm_cust_info
    -- WHERE cst_id IS NOT NULL inside it applies your earlier decision to drop rows with no ID.
    -- That WHERE works, because cst_id already exists in the table.
	where cst_id = 29466 is not null
) as numbered
-- The outer WHERE flag_last = 1 keeps only the newest row per customer
-- It works because, from the outer query's point of view, flag_last is an ordinary column.
where flag_last = 1;

-- Rows in bronze
SELECT COUNT(*) FROM bronze.crm_cust_info;

-- Rows with no ID
SELECT COUNT(*) FROM bronze.crm_cust_info WHERE cst_id IS NULL;

-- Rows silver will keep (one per customer)
SELECT COUNT(*)
FROM (
    SELECT cst_id,
           ROW_NUMBER() OVER (PARTITION BY cst_id ORDER BY cst_create_date DESC) AS flag_last
    FROM bronze.crm_cust_info
    WHERE cst_id IS NOT NULL
) AS numbered
WHERE flag_last = 1;

-- Checking for unwanted spaces
-- Expectation: No Results

select cst_gndr
from bronze.crm_cust_info
where cst_gndr != TRIM(cst_gndr); -- TRIM() removes spaces from both ends. If a value changes when trimmed,
										  -- it had extra spaces, so this query lists every first name that needs cleaning

select
	cst_id,
	cst_key,
	trim(cst_firstname) as cst_firstname,
	trim(cst_lastname) as cst_lastname,
	case
		when upper(trim(cst_marital_status)) = 'S' then 'Single'
        when upper(trim(cst_marital_status)) = 'M' then 'Married'
        else 'n/a'
	end as cst_marital_status,
    case
		when upper(trim(cst_gndr)) = 'F' then 'Female'
        when upper(trim(cst_gndr)) = 'M' then 'Male'
        else 'n/a'
	end as cst_gndr,
	cst_create_date
from(
	select *,
			row_number() over ( 
			partition by cst_id
			order by cst_create_date desc
		) as flag_last
	from bronze.crm_cust_info
	where cst_id = 29466 is not null
) as numbered
where flag_last = 1;


















