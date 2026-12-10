/*
  02_create_tables.sql
  Creates the empty complaints table (15 columns matching the CFPB CSV) and the mortgage_complaints view.

  WARNING: drops and recreates the complaints table, deleting all loaded data.
  Rerun only to rebuild from scratch, then reload with 03_load_data.py (about 47 minutes)
  and rerun 03b, 04 and 05.
*/


-- ===== DROP EXISTING OBJECTS =====

-- Views must be dropped before the table they depend on
DROP VIEW IF EXISTS complaints_clean;      -- built in 05
DROP VIEW IF EXISTS mortgage_complaints;
DROP TABLE IF EXISTS complaints;


-- ===== TABLE =====

CREATE TABLE complaints (
    complaint_id                    BIGINT PRIMARY KEY,   -- unique; verified no duplicates in source
    date_received                   DATE,
    product                         TEXT,
    sub_product                     TEXT,
    issue                           TEXT,
    sub_issue                       TEXT,
    company_public_response         TEXT,
    company                         TEXT,
    state                           TEXT,
    zip_code                        TEXT,                 -- text, not a number: keeps leading zeros
    tags                            TEXT,
    submitted_via                   TEXT,
    date_sent_to_company            DATE,
    company_response_to_consumer    TEXT,
    timely_response                 TEXT                  -- 'Yes' / 'No'
);


-- ===== VIEWS =====

-- Raw mortgage subset (original columns only). Used for the row-count check in 04.
-- For analysis, use complaints_clean WHERE product_group = 'Mortgage' (05).
CREATE VIEW mortgage_complaints AS
SELECT * FROM complaints
WHERE product = 'Mortgage';
/* Result: table and view created. \d complaints lists 15 columns and the complaints_pkey index. */