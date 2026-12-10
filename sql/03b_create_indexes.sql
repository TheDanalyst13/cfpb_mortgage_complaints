/*
  03b_create_indexes.sql
  Indexes that speed up the filters and groupings used throughout 04-06.
  Run after: 03_load_data.py. Building indexes after the load is faster than maintaining them during it.
  Rerunnable: IF NOT EXISTS skips any index that is already present.
*/


-- ===== INDEXES =====

-- Product: used by the mortgage_complaints view and by product_group in complaints_clean
CREATE INDEX IF NOT EXISTS idx_complaints_product ON complaints(product);
/* Result: created. Listed under Indexes in \d complaints, alongside complaints_pkey (primary key). */