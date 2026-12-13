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