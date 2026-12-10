"""
03_load_data.py
Loads the CFPB consumer complaints CSV into the PostgreSQL `complaints` table.

Before running:
    - Build the empty table with sql/02_create_tables.sql.
    - Put the source CSV at data/complaints.csv (the original is backed up on an external drive).
    - Create .env in the project root containing:
        DB_URL=postgresql+psycopg2://postgres:YOUR_PASSWORD@localhost:5432/cfpb

Run from the project root:
    uv run scripts/03_load_data.py

Result (2026-11-30): 18,216,229 rows loaded in 47.4 minutes; matches the source CSV row count.
Afterwards, run sql/03b_create_indexes.sql, then 04 and 05.
"""

import os
import time
from pathlib import Path

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, text

# ===== PATHS =====
PROJECT_ROOT = Path(__file__).resolve().parent.parent   # scripts/ -> project root
CSV_PATH = PROJECT_ROOT / "data" / "complaints.csv"

# ===== DATABASE CONNECTION =====
# Password stays in .env (ignored by Git), never in this script
load_dotenv(PROJECT_ROOT / ".env")
DB_URL = os.getenv("DB_URL")
if DB_URL is None:
    raise SystemExit("DB_URL not found. Check that .env exists in the project root and contains DB_URL=...")

engine = create_engine(DB_URL)

# ===== LOAD SETTINGS =====
TABLE_NAME = "complaints"
CHUNK_SIZE = 100_000   # rows read from the CSV at a time; keeps memory use low on a 5 GB file


def clean_column_names(df: pd.DataFrame) -> pd.DataFrame:
    """Match CSV headers to the schema in 02_create_tables.sql.

    Example: 'Timely response?' -> 'timely_response', 'Sub-product' -> 'sub_product'.
    """
    df.columns = (df.columns.str.strip()
                  .str.lower()
                  .str.replace(" ", "_", regex=False)
                  .str.replace("-", "_", regex=False)
                  .str.replace("?", "", regex=False))
    return df


def main():
    # Safety check 1: stop early if the CSV is missing
    if not CSV_PATH.exists():
        raise FileNotFoundError(f"CSV not found at {CSV_PATH}")

    # Safety check 2: stop if the table already has data (prevents duplicate-key errors on rerun)
    with engine.connect() as conn:
        existing = conn.execute(text(f"SELECT COUNT(*) FROM {TABLE_NAME}")).scalar_one()
    if existing > 0:
        raise SystemExit(
            f"'{TABLE_NAME}' already has {existing:,} rows. "
            "Rerun sql/02_create_tables.sql to reset it, then run this script again."
        )

    start = time.time()
    total_rows = 0

    # Read the CSV in chunks so only one chunk is in memory at a time
    reader = pd.read_csv(
        CSV_PATH,
        chunksize=CHUNK_SIZE,
        low_memory=False,
        dtype={"ZIP code": str},                                # keep leading zeros
        parse_dates=["Date received", "Date sent to company"],  # store as real dates
    )

    # Append each chunk; the table structure comes from 02_create_tables.sql, never from pandas
    for chunk in reader:
        chunk = clean_column_names(chunk)
        chunk.to_sql(
            TABLE_NAME,
            engine,
            if_exists="append",
            index=False,
            method="multi",
            chunksize=10_000,   # rows per INSERT batch
        )
        total_rows += len(chunk)
        print(f"Loaded {total_rows:,} rows... ({time.time() - start:,.0f}s)")

    engine.dispose()
    print(f"Done. {total_rows:,} rows loaded into '{TABLE_NAME}' "
          f"in {(time.time() - start) / 60:,.1f} minutes")


if __name__ == "__main__":
    main()
