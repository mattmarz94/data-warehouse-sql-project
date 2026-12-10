"""
Exploration notebook for the bronze load.
Step-by-step walkthrough of load_bronze.py plus data experiments.
Not part of the pipeline.
"""

# %% Which Python is this?
import sys

sys.executable

# %% Setup: imports, connection, project root, sources
import os
from pathlib import Path

import pandas as pd
from dotenv import find_dotenv, load_dotenv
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
PROJECT_ROOT = Path(find_dotenv()).parent

SOURCES = {
    "crm_cust_info": "source_crm/cust_info.csv",
    "crm_prd_info": "source_crm/prd_info.csv",
    "crm_sales_details": "source_crm/sales_details.csv",
    "erp_cust_az12": "source_erp/cust_az12.csv",
    "erp_loc_a101": "source_erp/loc_a101.csv",
    "erp_px_cat_g1v2": "source_erp/px_cat_g1v2.csv",
}

# %% 1. What does SOURCES.items() give you?
list(SOURCES.items())

# %% 2. Take just the first pair
first_pair = list(SOURCES.items())[0]
first_pair

# %% 3. Split the pair into two variables
table, path = first_pair
table, path

# %% 4. The repo root
PROJECT_ROOT

# %% 5. Add the datasets folder
PROJECT_ROOT / "datasets"

# %% 6. Add the path from SOURCES
full_path = PROJECT_ROOT / "datasets" / path
full_path

# %% 7. Does a file actually exist at that address?
full_path.exists()

# %% 8. Read the file into a DataFrame as raw text
df = pd.read_csv(full_path, dtype=str, keep_default_na=False, na_values=[""])
df.shape

# %% 9. What the function would return
len(df)

# %% 10. Build the SQL text with an f-string
sql = f"TRUNCATE TABLE bronze.{table}"
sql

# %% 11. Row count before the truncate
with engine.connect() as conn:
    before = conn.execute(text(f"SELECT COUNT(*) FROM bronze.{table}")).scalar()
before

# %% 12. Run the truncate (WARNING: empties the table until step 14 refills it)
with engine.begin() as conn:
    conn.execute(text(sql))

# %% 13. Row count after the truncate
with engine.connect() as conn:
    after_truncate = conn.execute(text(f"SELECT COUNT(*) FROM bronze.{table}")).scalar()
after_truncate

# %% 14. Insert the DataFrame
with engine.begin() as conn:
    rows_inserted = df.to_sql(
        table, conn, schema="bronze", if_exists="append", index=False
    )
rows_inserted

# %% 15. Row count after the insert
with engine.connect() as conn:
    after_insert = conn.execute(text(f"SELECT COUNT(*) FROM bronze.{table}")).scalar()
after_insert

# %% Experiment: let pandas guess types
df_guess = pd.read_csv(full_path)
df_guess.dtypes

# %% Experiment: raw-text version for comparison
df.dtypes

# %% Experiment: compare the first few IDs side by side
df_guess["cst_id"].head(), df["cst_id"].head()

# %% Data quality: rows with a blank customer ID
df[df["cst_id"].isna()]

# %% Data quality: how many blank IDs
df["cst_id"].isna().sum()

# %% Validation walkthrough a. What execute() returns before .scalar()
with engine.connect() as conn:
    raw_result = conn.execute(text("SELECT COUNT(*) FROM bronze.crm_cust_info")).all()
raw_result

# %% Validation walkthrough b. .scalar() pulls out the single value
with engine.connect() as conn:
    one_count = conn.execute(text("SELECT COUNT(*) FROM bronze.crm_cust_info")).scalar()
one_count

# %% Validation walkthrough c. Looping over a dict gives its keys
list(SOURCES)

# %% Validation walkthrough d. The f-string for one table
f"SELECT COUNT(*) FROM bronze.{table}"


# %% Bare expressions: only the last one shows
table = "crm_cust_info"
f">> Truncating table: bronze.{table}"
f">> Inserting data into: bronze.{table}"

# %% print(): every line shows
print(f">> Truncating table: bronze.{table}")
print(f">> Inserting data into: bronze.{table}")

# %%
# %% Trying out perf_counter()
import time

time.perf_counter()

# %% Measure a pause
start = time.perf_counter()
time.sleep(1.5)  # wait 1.5 seconds on purpose
end = time.perf_counter()
end - start

# %% Time for reading a CSV
start = time.perf_counter()
df = pd.read_csv(full_path, dtype=str, keep_default_na=False, na_values=[""])
elapsed = time.perf_counter() - start
elapsed

# %% Format it for a message
f"read {len(df)} rows in {elapsed:.2f}s"
# %%
