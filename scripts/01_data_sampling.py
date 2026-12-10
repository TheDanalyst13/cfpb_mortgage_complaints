"""
01_data_sampling.py
First look at the CFPB complaints CSV (about 5 GB) without loading the whole file:
column names, data types, a few sample rows, and a full row count.

Run from the project root (requires data/complaints.csv):
    uv run scripts/01_data_sampling.py

Result (2026-11-29):
    15 columns (no consumer narrative, consent or disputed fields in this download)
    18,216,229 rows; 18,216,229 unique complaint IDs (no duplicates)
"""

from pathlib import Path

import pandas as pd

# ===== PATHS =====
PROJECT_ROOT = Path(__file__).resolve().parent.parent   # scripts/ -> project root
CSV_PATH = PROJECT_ROOT / "data" / "complaints.csv"

if not CSV_PATH.exists():
    raise SystemExit(f"CSV not found at {CSV_PATH}")

# ===== DISPLAY SETTINGS =====
# Show all columns instead of hiding some with "..."
pd.set_option("display.max_columns", None)
pd.set_option("display.width", 200)

# ===== SAMPLE =====
# Read only the first 1,000 rows: fast and low-memory, enough for pandas to infer data types
sample = pd.read_csv(CSV_PATH, nrows=1_000, low_memory=False)

print("Columns and data types:")
print(sample.dtypes, "\n")

print("First 3 rows:")
print(sample.head(3), "\n")

# ===== ROW COUNT =====
# Read one column across the whole file: a full row count without loading every column
ids = pd.read_csv(CSV_PATH, usecols=["Complaint ID"])
print(f"Rows in CSV: {len(ids):,}")
print(f"Unique complaint IDs: {ids['Complaint ID'].nunique():,}")