"""
=============================================================
Load Bronze Layer
=============================================================
Purpose:
    Full load of six source CSVs (CRM and ERP) into the MySQL bronze
    database. Each table is truncated, then reloaded with every value
    kept as raw text. Row counts are then validated against the database.

WARNING:
    Truncates all six bronze tables before reloading them.
"""

# %% Imports
import os
from pathlib import Path

import pandas as pd
from dotenv import find_dotenv, load_dotenv
from sqlalchemy import URL, create_engine, text

# %% Connect to MySQL
load_dotenv()

url = URL.create(
    "mysql+pymysql",
    username=os.getenv("MYSQL_USER"),
    password=os.getenv("MYSQL_PASSWORD"),
    host=os.getenv("MYSQL_HOST"),
    port=int(os.getenv("MYSQL_PORT")),
    database="bronze",
)
engine = create_engine(url)

with engine.connect() as conn:
    version = conn.execute(text("SELECT VERSION()")).scalar()
version

# %% Project root (folder containing .env)
PROJECT_ROOT = Path(find_dotenv()).parent


# %% Full-load function
def load_csv_to_bronze(csv_path, table):
    """Full load: truncate a bronze table, then insert every row of a CSV as raw text."""
    df = pd.read_csv(csv_path, dtype=str, keep_default_na=False, na_values=[""])
    with engine.begin() as conn:
        conn.execute(text(f"TRUNCATE TABLE bronze.{table}"))
        df.to_sql(table, conn, schema="bronze", if_exists="append", index=False)
    return len(df)


# %% Which file feeds which table
SOURCES = {
    "crm_cust_info": "source_crm/cust_info.csv",
    "crm_prd_info": "source_crm/prd_info.csv",
    "crm_sales_details": "source_crm/sales_details.csv",
    "erp_cust_az12": "source_erp/cust_az12.csv",
    "erp_loc_a101": "source_erp/loc_a101.csv",
    "erp_px_cat_g1v2": "source_erp/px_cat_g1v2.csv",
}

# %% Load all six tables
results = {
    table: load_csv_to_bronze(PROJECT_ROOT / "datasets" / path, table)
    for table, path in SOURCES.items()
}
results

# %% Count rows in each bronze table
with engine.connect() as conn:
    db_counts = {
        table: conn.execute(text(f"SELECT COUNT(*) FROM bronze.{table}")).scalar()
        for table in SOURCES
    }
db_counts

# %% Validate: rows read from file vs rows in MySQL
validation = pd.DataFrame({"rows_read": results, "rows_in_db": db_counts})
validation["match"] = validation["rows_read"] == validation["rows_in_db"]
validation
