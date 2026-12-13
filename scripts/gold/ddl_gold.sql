/*
Create Gold Views

Purpose:
    Creates the gold layer as views over silver: business-ready dimension and fact tables in a star schema.
    Views store no data. Each query reads the current silver tables.
*/
create or replace view gold.dim_customers as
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
    

create or replace view gold.dim_products as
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
where prd_end_dt is null;	-- current version of each product only

create or replace view gold.fact_sales as
select 
	sd.sls_ord_num as order_number,
    pr.product_key,
	cu.customer_key,
    sd.sls_order_dt as order_date,
    sd.sls_ship_dt as shipping_date,
    sd.sls_due_dt as due_date,
    sd.sls_sales as sales_amount,
    sd.sls_quantity as quantity,
    sd.sls_price as price
from silver.crm_sales_details sd
left join gold.dim_products pr
	on sd.sls_prd_key = pr.product_number
left join gold.dim_customers cu
	on sd.sls_cust_id = cu.customer_id;

