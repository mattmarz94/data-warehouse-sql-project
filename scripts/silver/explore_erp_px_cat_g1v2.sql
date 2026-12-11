select * from bronze.erp_px_cat_g1v2;

/*
		# id        	 cat          subcat      				 maintenance
		'AC_BR',	 'Accessories',	 'Bike Racks', 					'Yes'
		'AC_BS',	 'Accessories',	 'Bike Stands',	 				'No'
		'AC_BC',	 'Accessories',	 'Bottles and Cages',		    'No'
		'AC_CL',	 'Accessories',	 'Cleaners', 					'Yes'
		'AC_FE',	 'Accessories',	 'Fenders', 					'No'
		'AC_HE',	 'Accessories',	 'Helmets', 					'Yes'
		'AC_HP',	 'Accessories',	 'Hydration Packs',			    'No'
		'AC_LI',	 'Accessories',	 'Lights', 						'Yes'
		'AC_LO',	 'Accessories',	 'Locks', 						'Yes'
		'AC_PA',	 'Accessories',	 'Panniers',				    'No'
*/
-- checking the silver db table we see the id's are matching
select * from silver.crm_prd_info;

-- now checking the distinct values in the cat
select distinct cat, length(cat) as cat_len
from bronze.erp_px_cat_g1v2
order by cat;

select distinct subcat, length(subcat) as subcat_len
from bronze.erp_px_cat_g1v2
order by subcat;

select distinct maintenance, length(maintenance) as maintenance_len
from bronze.erp_px_cat_g1v2
order by maintenance;

-- checking for unwanted spaces in each cat
select *
from bronze.erp_px_cat_g1v2
where cat != trim(cat) or subcat != trim(subcat) or maintenance != trim(maintenance);

-- making sure ids all match
select id, count(*)
from bronze.erp_px_cat_g1v2
group by id
having count(*) > 1 or id is null;

-- final results
select 
	id,
    cat,
    subcat,
    maintenance
from bronze.erp_px_cat_g1v2;








