# %% Which Python is this?
import sys

sys.executable

# %% Connect to MySQL
import os
from dotenv import load_dotenv
from sqlalchemy import URL, create_engine, text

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

# %% Read imports and project root
from pathlib import Path
from dotenv import find_dotenv
import pandas as pd

PROJECT_ROOT = Path(find_dotenv()).parent


# %% function to fully load the dataset files
def load_csv_to_bronze(csv_path, table):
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
# %%
list(SOURCES.items())
# %%
first_pair = list(SOURCES.items())[0]
first_pair

# %%
table, path = first_pair
table, path

# %%
PROJECT_ROOT
# %%
PROJECT_ROOT / "datasets"

# %%
full_path = PROJECT_ROOT / "datasets" / path
full_path
# %%

# %% 7. Does a file actually exist at that address?
full_path.exists()

# %% 8. Read it
df = pd.read_csv(full_path, dtype=str, keep_default_na=False, na_values=[""])
df.shape

# %% 9. What the function would return
len(df)

# %% building sql text with an f.string
sql = f"Truncate Table bronze.{table}"
sql
# %% grabbing the rows from the .{table}
with engine.connect() as conn:
    before = conn.execute(text(f"SELECT COUNT(*) FROM bronze.{table}")).scalar()
before

# %% run the truncate
with engine.begin() as conn:
    conn.execute(text(sql))

# %% 13. Count again after the truncate
with engine.connect() as conn:
    after_truncate = conn.execute(text(f"SELECT COUNT(*) FROM bronze.{table}")).scalar()
after_truncate
# %%
with engine.begin() as conn:
    rows_inserted = df.to_sql(
        table, conn, schema="bronze", if_exists="append", index=False
    )
rows_inserted
# %% 15. Count one last time
with engine.connect() as conn:
    after_insert = conn.execute(text(f"SELECT COUNT(*) FROM bronze.{table}")).scalar()
after_insert

# %%
df_guess = pd.read_csv(full_path)
df_guess
# %%
df_guess.dtypes
