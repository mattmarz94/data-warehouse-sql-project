-- The current time with microseconds
select now(6);

-- save a start time in a variable
set @start = now(6);
select @start;

-- reloading smallest table and then asking how many rows the insert added
truncate table silver.erp_px_cat_g1v2;

insert into silver.erp_px_cat_g1v2 (id, cat, subcat, maintenance)
select 
	id, 
	cat, 
	subcat, 
	maintenance 
from bronze.erp_px_cat_g1v2;

select row_count();

-- saving an end time and calculate the difference in seconds
set @end = now(6);
select timestampdiff(microsecond, @start, @end) / 1000000 as seconds;


-- combining the pieces into one log entry 
set @start = now(6);

truncate table silver.erp_px_cat_g1v2;

insert into silver.erp_px_cat_g1v2 (id, cat, subcat, maintenance)
select
	id,
	cat,
	subcat,
	maintenance
from bronze.erp_px_cat_g1v2;

set @rows = row_count();
set @end  = now(6);

insert into silver.load_log (
	table_name,
    rows_loaded,
	started_at,
    finished_at,
    seconds
)
values (
    'erp_px_cat_g1v2',
    @rows,
    @start,
    @end,
    timestampdiff(microsecond, @start, @end) / 1000000
);

select * from silver.load_log;