# data-warehouse-sql-project

# SQL Data Warehouse (MySQL + Python)

I built a data warehouse that takes raw CSV exports from two source systems (a CRM and an ERP) and turns them into a clean star schema ready for reporting. It follows a medallion architecture with bronze, silver and gold layers, built in MySQL with Python handling the raw loads.

---

## Architecture

![Data flow](docs/Data_Flow_Diagram.png)

| Layer      | What it does                                                             | Built with                  |
| ---------- | ------------------------------------------------------------------------ | --------------------------- |
| **Bronze** | Raw data loaded exactly as delivered from the CSV files, nothing changed | Python (pandas, SQLAlchemy) |
| **Silver** | Cleaned and standardized data, one table per source table                | MySQL stored procedure      |
| **Gold**   | Business-ready star schema for reporting                                 | MySQL views                 |

Each layer only reads from the one before it. If something in silver is wrong I can rebuild it from bronze, and bronze can always be reloaded from the source files.

---

## Tech stack

- MySQL 8.4 LTS
- MySQL Workbench
- Python (pandas, SQLAlchemy, PyMySQL, python-dotenv)
- VS Code
- draw.io for the diagrams
- Git and GitHub

---

## Repository structure

```
data-warehouse-sql-project/
├── datasets/
│   ├── source_crm/          cust_info, prd_info, sales_details
│   └── source_erp/          cust_az12, loc_a101, px_cat_g1v2
├── docs/
│   ├── data_flow.png
│   ├── integration_model.png
│   ├── star_schema.png
│   ├── data_catalog.md
│   └── sql_server_to_mysql.md
├── scripts/
│   ├── init_database.sql
│   ├── bronze/              table DDL, Python loader, exploration
│   ├── silver/              table DDL, load procedure, load log, exploration
│   └── gold/                view DDL, exploration
└── tests/
    ├── quality_checks_silver.sql
    └── quality_checks_gold.sql
```

The `explore_` files are where I worked out each cleaning rule before writing it for real. I kept them because they show why each rule exists.

---

## How to run it

1. **Create the databases.** Run `scripts/init_database.sql` in MySQL Workbench. This creates `bronze`, `silver` and `gold`.

2. **Create the bronze tables.** Run `scripts/bronze/creating_crm_tables.sql` and `scripts/bronze/creating_erp_tables.sql`.

3. **Set up Python.** From the project root

   ```
   python -m venv .venv
   .venv\Scripts\Activate.ps1
   python -m pip install -r requirements.txt
   ```

   Then create a `.env` file in the root with your MySQL connection details

   ```
   MYSQL_USER=root
   MYSQL_PASSWORD=your_password
   MYSQL_HOST=127.0.0.1
   MYSQL_PORT=3306
   ```

   The `.env` file is in `.gitignore`, so passwords never get committed.

4. **Load bronze.** Run `scripts/bronze/load_bronze.py`. It truncates and reloads all six bronze tables, prints rows and load time per table, and checks that every row in each file made it into MySQL.

5. **Create the silver tables and procedure.** Run `scripts/silver/ddl_silver.sql`, `scripts/silver/ddl_load_log.sql` and `scripts/silver/proc_load_silver.sql`.

6. **Load silver.**

   ```sql
   call silver.load_silver();
   select * from silver.load_log order by log_id desc limit 6;
   ```

7. **Create the gold views.** Run `scripts/gold/ddl_gold.sql`.

8. **Run the quality checks.** Run `tests/quality_checks_silver.sql` and `tests/quality_checks_gold.sql`. Each check has a comment saying what a pass looks like.

---

## Data quality

Bronze keeps the data exactly as it came in, so all the problems are still visible there. These are the main things I found and how silver handles them.

- **Bad customer records.** The CRM had 18,494 customer rows, but 4 had no ID and 6 were older duplicate versions of the same customer. Silver keeps the newest record per customer, which leaves 18,484. That matches both ERP customer tables exactly, which is how I knew the rule was right.
- **Broken product dates.** Product end dates in the source came before their start dates, which is impossible. I ignored them and rebuilt each end date as the day before the next version starts, using `lead()`.
- **Sales that didn't add up.** 33 rows broke the rule sales = quantity × price (missing, zero, negative or mismatched values). I trusted quantity and recalculated sales and price. After the fix, 0 rows break the rule.
- **Keys that didn't match between systems.** The ERP stored customer keys with a `NAS` prefix on some rows and dashes on others. Silver strips those so every ERP record matches a CRM customer.
- **A category code mismatch.** 7 pedal products use category `CO_PE` in the CRM, but the ERP calls pedals `CO_PD`. I kept this as-is instead of patching it, documented it, and in a real job I'd raise it with the source system owners.

Other fixes include trimming extra spaces, mapping codes like `M` and `F` to full words, setting future birthdates to null, and expanding country abbreviations.

---

## Gold data model

![Star schema](docs/star_schema_data_mart.png)

Gold is a star schema with one fact table (`fact_sales`, one row per sales order line) and two dimensions (`dim_customers` and `dim_products`). The fact table connects to the dimensions through surrogate keys generated by the warehouse, not the source system IDs.

Every column is documented in the [data catalog](docs/DataCatalog.md).
