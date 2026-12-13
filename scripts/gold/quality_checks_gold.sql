select * from gold.dim_customers limit 10;

-- expect 18,484
select count(*) from gold.dim_customers;

-- expect Female, Male, n/a
select distinct gender from gold.dim_customers;

-- checking gold products
-- current product count
select count(*) from gold.dim_products;

-- duplicate product numbers: expect no rows
select product_number, count(*)
from gold.dim_products
group by product_number
having count(*) > 1;

-- the pedals: expect category 'n/a'
select product_number, product_name, category
from gold.dim_products
where category = 'n/a';


-- cheking gold fact sales

-- Row count. Expect 60,398
select count(*) from gold.fact_sales;

-- Sales with no matching product or customer. Expect 0.
select count(*)
from gold.fact_sales
where product_key is null or customer_key is null;

-- Every fact row connects to both dimensions. Expect no rows.
select f.order_number
from gold.fact_sales f
left join gold.dim_customers c
	on f.customer_key = c.customer_key
left join gold.dim_products p 
	on f.product_key = p.product_key
where c.customer_key is null or p.product_key is null;