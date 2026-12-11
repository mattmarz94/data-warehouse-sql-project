-- Building procedure for Silver database

-- removing older version
drop procedure if exists silver.load_silver;

delimiter $$

create procedure silver.load_silver()
begin
    -- local variables for logging (declare must come first)
	declare v_table  varchar(50);
    declare v_start  datetime(6);
    declare v_end    datetime(6);
    declare v_rows   int;
    declare v_error  text;

    -- Error handler: log the failure, then re-raise the error
    declare exit handler for sqlexception
    begin
        get diagnostics condition 1 v_error = message_text;

        insert into silver.load_log
            (table_name, rows_loaded, started_at, finished_at, seconds, status, error_message)
        values
            (v_table, null, v_start, now(6),
             timestampdiff(microsecond, v_start, now(6)) / 1000000,
             'failed', left(v_error, 500));

        resignal;
    end;
    
	 -- crm_cust_info
	set v_table = 'crm_cust_info';
    set v_start = now(6);

    truncate table silver.crm_cust_info;
	insert into silver.crm_cust_info (
		cst_id,
		cst_key,
		cst_firstname,
		cst_lastname,
		cst_marital_status,
		cst_gndr,
		cst_create_date
	)
	select
		cst_id,
		cst_key,
		trim(cst_firstname) as cst_firstname,
		trim(cst_lastname)  as cst_lastname,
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
	from (
		select *,
			   row_number() over (partition by cst_id order by cst_create_date desc) as flag_last
		from bronze.crm_cust_info
		where cst_id is not null
	) as numbered
	where flag_last = 1;
    
    set v_rows = row_count();
    set v_end  = now(6);

    insert into silver.load_log (table_name, rows_loaded, started_at, finished_at, seconds)
    values ('crm_cust_info', v_rows, v_start, v_end,
            timestampdiff(microsecond, v_start, v_end) / 1000000);

	-- truncating silver table to then insert the crm_prd_info data into the table
    set v_table = 'crm_prd_info';
    set v_start = now(6);
    
	truncate table silver.crm_prd_info;
    
	insert into silver.crm_prd_info (
		prd_id,
		cat_id,
		prd_key,
		prd_nm,
		prd_cost,
		prd_line,
		prd_start_dt,
		prd_end_dt
	)
	select
		prd_id,
		replace(substring(prd_key, 1, 5), '-', '_') as cat_id,
		substring(prd_key, 7) as prd_key,
		trim(prd_nm) as prd_nm,
		coalesce(prd_cost, 0) as prd_cost,
		case upper(trim(prd_line)) 
			when 'M' then 'Mountain'
			when 'R' then 'Road'
			when 'S' then 'Other Sales'
			when 'T' then 'Touring'
			else 'n/a'
		end as prd_line,
		cast(prd_start_dt as date) as prd_start_dt,
		cast(
			lead(prd_start_dt) over (partition by prd_key order by prd_start_dt) - interval 1 day
		as date) as prd_end_dt
	from bronze.crm_prd_info;
    
    set v_rows = row_count();
    set v_end  = now(6);

    insert into silver.load_log (table_name, rows_loaded, started_at, finished_at, seconds)
    values ('crm_prd_info', v_rows, v_start, v_end,
            timestampdiff(microsecond, v_start, v_end) / 1000000);

	-- truncating silver table to then insert the crm_sales_details data into the table
    set v_table = 'crm_sales_details';
    set v_start = now(6);
    
	truncate table silver.crm_sales_details;
    
	insert into silver.crm_sales_details(
		sls_ord_num,
		sls_prd_key,
		sls_cust_id,
		sls_order_dt,
		sls_ship_dt,
		sls_due_dt,
		sls_sales,
		sls_quantity,
		sls_price
	)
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
		case 
			when sls_sales is null or sls_sales <= 0 or sls_sales != sls_quantity * abs(sls_price)
				then sls_quantity * abs(sls_price)
			else sls_sales
		end as sls_sales,
		sls_quantity,
		case 
			when sls_price is null or sls_price <= 0
				then sls_sales / nullif(sls_quantity, 0)
			else sls_price
		end as sls_price
	from bronze.crm_sales_details;
    
    set v_rows = row_count();
    set v_end  = now(6);

    insert into silver.load_log (table_name, rows_loaded, started_at, finished_at, seconds)
    values ('crm_sales_details', v_rows, v_start, v_end,
            timestampdiff(microsecond, v_start, v_end) / 1000000);

	-- truncating silver table to then insert the erp_cust_az12 data into the table
    set v_table = 'erp_cust_az12';
    set v_start = now(6);
    
	truncate table silver.erp_cust_az12;
    
	insert into silver.erp_cust_az12 (cid, bdate, gen)
	select
		case
			when cid like 'NAS%' then substring(cid, 4)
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
    
    set v_rows = row_count();
    set v_end  = now(6);

    insert into silver.load_log (table_name, rows_loaded, started_at, finished_at, seconds)
    values ('erp_cust_az12', v_rows, v_start, v_end,
            timestampdiff(microsecond, v_start, v_end) / 1000000);

	-- Inserting data the erp_loc_a101 into the silver database
    set v_table = 'erp_loc_a101';
    set v_start = now(6);
    
	truncate table silver.erp_loc_a101;
	insert into silver.erp_loc_a101 (cid, cntry)
	select
		replace(cid, '-', '') as cid,
		case
			when upper(trim(cntry)) in ('US', 'USA') then 'United States'
			when upper(trim(cntry)) = 'DE' then 'Germany'
			when trim(cntry) = '' or cntry is null then 'n/a'
			else trim(cntry)
		end as cntry
	from bronze.erp_loc_a101;
    
    set v_rows = row_count();
    set v_end  = now(6);

    insert into silver.load_log (table_name, rows_loaded, started_at, finished_at, seconds)
    values ('erp_loc_a101', v_rows, v_start, v_end,
            timestampdiff(microsecond, v_start, v_end) / 1000000);
		
	-- erp_px_cat_g1v2
    set v_table = 'erp_px_cat_g1v2';
	set v_start = now(6);

    truncate table silver.erp_px_cat_g1v2;

    insert into silver.erp_px_cat_g1v2 (id, cat, subcat, maintenance)
    select id, cat, subcat, maintenance
    from bronze.erp_px_cat_g1v2;

    set v_rows = row_count();
    set v_end  = now(6);

    insert into silver.load_log (table_name, rows_loaded, started_at, finished_at, seconds)
    values ('erp_px_cat_g1v2', v_rows, v_start, v_end,
            timestampdiff(microsecond, v_start, v_end) / 1000000);
end $$

delimiter ;

/*
--> to run this:
call silver.load_silver();

--> to check
select * from silver.load_log order by log_id desc limit 6;
*/