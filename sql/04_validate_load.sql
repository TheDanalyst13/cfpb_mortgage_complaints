/*
  04_validate_load.sql
  Checks that the load is complete and profiles the raw data. Every cleaning rule in 05_data_cleaning.sql
  and every analysis window in 06_analysis.sql points back to a result recorded here.
  Read-only: no query in this file changes the database.

  Run after: 03_load_data.py (load) and 03b_create_indexes.sql.
  The final section uses complaints_clean, so it must run after 05_data_cleaning.sql.
*/


-- ===== LOAD CHECKS =====

-- Row counts: does the database match the source CSV?
SELECT COUNT(*) AS total_rows FROM complaints;
/* Result: 18,216,229 (source CSV: 18,216,229 rows, 18,216,229 unique complaint IDs). Complete load. */

SELECT COUNT(*) AS mortgage_rows FROM mortgage_complaints;
/* Result: 462,258 */

-- Date range
SELECT MIN(date_received), MAX(date_received) FROM complaints;
/* Result: 2011-12-01 to 2026-10-06.
   Decision: 2011 and 2026 are partial years; trends use 2012-2025 (see 06 header). */

-- NULL counts by column, by product
SELECT product,
    COUNT(*)                                       AS total_rows,
    COUNT(*) - COUNT(complaint_id)                 AS complaint_id_nulls,    -- always 0: primary key
    COUNT(*) - COUNT(date_received)                AS date_received_nulls,
    COUNT(*) - COUNT(sub_product)                  AS sub_product_nulls,
    COUNT(*) - COUNT(issue)                        AS issue_nulls,
    COUNT(*) - COUNT(sub_issue)                    AS sub_issue_nulls,
    COUNT(*) - COUNT(company_public_response)      AS company_public_response_nulls,
    COUNT(*) - COUNT(company)                      AS company_nulls,
    COUNT(*) - COUNT(state)                        AS state_nulls,
    COUNT(*) - COUNT(zip_code)                     AS zip_code_nulls,
    COUNT(*) - COUNT(tags)                         AS tags_nulls,
    COUNT(*) - COUNT(submitted_via)                AS submitted_via_nulls,
    COUNT(*) - COUNT(date_sent_to_company)         AS date_sent_to_company_nulls,
    COUNT(*) - COUNT(company_response_to_consumer) AS company_response_nulls,
    COUNT(*) - COUNT(timely_response)              AS timely_response_nulls
FROM complaints
GROUP BY product
ORDER BY total_rows DESC;
/* Result: no NULLs in key columns (date_received, company, timely_response). tags, sub_product, sub_issue
   and company_public_response are NULL where expected for optional fields.
   Full results: results/profiling_nulls_by_product.csv */


-- ===== PROFILING: PRODUCTS =====

-- Are any mortgage complaints filed under other product labels?
SELECT product, COUNT(*)
FROM complaints
WHERE product ILIKE '%mortgage%'
GROUP BY product;
/* Result: only 'Mortgage'.
   Decision: the mortgage_complaints view and product_group need no extra mortgage labels. */

-- Product labels: count and active dates (which labels were renamed?)
SELECT product,
       COUNT(*)           AS complaints,
       MIN(date_received) AS first_seen,
       MAX(date_received) AS last_seen
FROM complaints
GROUP BY product
ORDER BY product;
/* Result: 21 labels. Nearly every label starts or ends around 2017-04-21/24 or 2023-08-24/25,
   two CFPB relabelings. Full results: results/profiling_product_labels.csv
   Decision: 21 labels combined into 9 product groups (product_group in 05). */

-- Credit card labels by year: is "Credit card or prepaid card" a temporary merged label?
SELECT EXTRACT(YEAR FROM date_received) AS year_received,
       product,
       COUNT(*) AS complaints
FROM complaints
WHERE product IN ('Credit card', 'Credit card or prepaid card')
GROUP BY year_received, product
ORDER BY year_received, product;
/* Result: "Credit card" has no complaints 2018-2022; "Credit card or prepaid card" covers 2017-2023.
   2023 shows both labels because of the Aug 2023 relabeling.
   Decision: "Credit card", "Prepaid card" and "Credit card or prepaid card" combined into one group (05). */


-- ===== PROFILING: RESPONSES AND TIMELINESS =====

-- Company response values
SELECT company_response_to_consumer, COUNT(*) AS complaints
FROM complaints
GROUP BY company_response_to_consumer
ORDER BY complaints DESC;
/* Result:
     Closed with explanation            11,185,974
     Closed with non-monetary relief     6,110,023
     In progress                           624,074
     Closed with monetary relief           220,866
     Untimely response                      34,489
     Closed without relief                  17,867
     Closed                                 17,611
     Closed with relief                      5,304
     NULL                                       21
   Total 18,216,229. */

-- Response labels: active dates (were any retired?)
SELECT company_response_to_consumer, COUNT(*),
       MIN(date_received) AS first_seen,
       MAX(date_received) AS last_seen
FROM complaints
GROUP BY company_response_to_consumer
ORDER BY first_seen;
/* Result:
     Closed with relief                     5,304    2011-12-01    2012-05-29
     Closed with explanation           11,185,974    2011-12-01    2026-10-06
     Untimely response                     34,489    2011-12-01    2026-09-20
     Closed without relief                 17,867    2011-12-01    2012-10-15
     Closed                                17,611    2011-12-02    2017-04-21
     Closed with non-monetary relief    6,110,023    2011-12-05    2026-10-06
     Closed with monetary relief          220,866    2011-12-06    2026-10-02
     NULL                                      21    2018-01-03    2024-05-31
     In progress                          624,074    2019-10-24    2026-10-06
   Legacy labels overlap the current ones in 2011-2012, so the monetary/non-monetary split covers
   nearly the whole dataset. "Closed" ends at the Apr 2017 relabeling.
   Decision: outcome_group (05) maps "Closed with relief" -> Relief; "Closed without relief" and
   "Closed" -> No relief; NULL -> Unknown. */

-- In-progress complaints by year received: open caseload or aged backlog?
SELECT EXTRACT(YEAR FROM date_received) AS year_received,
       COUNT(*) AS in_progress
FROM complaints
WHERE company_response_to_consumer = 'In progress'
GROUP BY year_received
ORDER BY year_received;
/* Result: 2019: 1; 2021: 1; 2025: 283; 2026: 623,789.
   99.95% were received in 2026: normal open cases, not an aged backlog.
   Decision: 2026 excluded from outcome metrics (outcomes incomplete). Mortgage-specific open share is
   checked in 06 (Analysis 5 pre-check). */

-- timely_response values
SELECT timely_response, COUNT(*)
FROM complaints
GROUP BY timely_response
ORDER BY COUNT(*) DESC;
/* Result: Yes 18,105,674; No 110,555 (0.6% late). Only two values, no NULLs. */

-- Does timely_response agree with company_response_to_consumer?
SELECT company_response_to_consumer, timely_response, COUNT(*)
FROM complaints
GROUP BY company_response_to_consumer, timely_response
ORDER BY company_response_to_consumer, timely_response;
/* Result: all 34,489 "Untimely response" rows are timely_response = 'No' (fields agree).
   The other 76,066 'No' rows were late but still closed (76,066 + 34,489 = 110,555).
   Late rate by outcome: non-monetary relief ~0.08%; explanation ~0.6%; monetary relief ~1.2%.
   "In progress" rows are all 'Yes'.
   Decision: timely_response = 'No' -> late-response rate; "Untimely response" -> non-response rate. */


-- ===== PROFILING: DATES =====

-- Complaints sent to the company before the CFPB received them (should be 0)
SELECT COUNT(*) AS sent_before_received
FROM complaints
WHERE date_sent_to_company < date_received;
/* Result: 7,050 (0.04%) */

-- Size and timing of the negative gaps
SELECT date_sent_to_company - date_received AS days_diff,
       COUNT(*) AS complaints,
       MIN(date_received) AS earliest,
       MAX(date_received) AS latest
FROM complaints
WHERE date_sent_to_company < date_received
GROUP BY days_diff
ORDER BY days_diff;
/* Result: all 7,050 are exactly -1 day, received 2011-12-02 to 2014-04-26.
   A consistent early-period recording offset, likely same-day forwards.
   Decision: treated as 0 days in days_to_send (05). */

-- Days from CFPB receipt to company: distribution
SELECT
    CASE
        WHEN date_sent_to_company IS NULL               THEN 'Missing date'
        WHEN date_sent_to_company - date_received < 0   THEN 'Negative (error)'
        WHEN date_sent_to_company - date_received = 0   THEN 'Same day'
        WHEN date_sent_to_company - date_received <= 7  THEN '1-7 days'
        WHEN date_sent_to_company - date_received <= 30 THEN '8-30 days'
        ELSE 'Over 30 days'
    END AS days_to_send,
    COUNT(*) AS complaints
FROM complaints
GROUP BY days_to_send
ORDER BY complaints DESC;
/* Result:
     Same day            17,095,433    93.8%
     1-7 days               806,784     4.4%
     8-30 days              215,764     1.2%
     Over 30 days            91,198     0.5%
     Negative (error)         7,050     0.04%
   No missing dates. days_to_send measures CFPB routing, not company resolution time; the dataset has
   no resolution date (noted in README limitations). */


-- ===== PROFILING: MORTGAGE ISSUES (requires complaints_clean from 05) =====

-- Mortgage issue labels: count and active dates (check for relabeling)
SELECT issue,
       COUNT(*)           AS complaints,
       MIN(date_received) AS first_seen,
       MAX(date_received) AS last_seen
FROM complaints_clean
WHERE product_group = 'Mortgage'
GROUP BY issue
ORDER BY first_seen, complaints DESC;
/* Result: 18 issue labels. All six original issues end 2017-04-21/22; their replacements start
   2017-04-21/24 (same relabeling as products). Eight credit-reporting issues (9,583 complaints) start
   in 2017; one was renamed in Aug 2023.
     Old (to Apr 2017)                               New (Apr 2017 on)
     Loan modification,collection,foreclosure  ->  Struggling to pay mortgage
     Loan servicing, payments, escrow account  ->  Trouble during payment process
     Application, originator, mortgage broker  ->  Applying for a mortgage or refinancing...
     Credit decision / Underwriting            ->  Applying for a mortgage or refinancing...
     Settlement process and costs              ->  Closing on a mortgage
     Other                                     ->  Other
   Decision: mapped into mortgage_issue_group and mortgage_stage (05). The mapping is approximate;
   Apr 2017 is marked as a break in trend charts. */

-- When were mortgage sub-issues recorded?
SELECT EXTRACT(YEAR FROM date_received) AS year_received,
       COUNT(*)                         AS complaints,
       COUNT(sub_issue)                 AS with_sub_issue,
       ROUND(100.0 * COUNT(sub_issue) / COUNT(*), 1) AS pct_with_sub_issue
FROM complaints_clean
WHERE product_group = 'Mortgage'
  AND mortgage_stage IN ('Servicing', 'Origination')
GROUP BY year_received
ORDER BY year_received;
/* Result: 0% coverage 2011-2022; 32.1% in 2023; 100% 2024-2026 (74,909 complaints with a sub-issue).
   Mortgage sub-issues were introduced with the Aug 2023 relabeling.
   Decision: sub-issue analysis (06, Analysis 4b) limited to 2023-08-25 onward. */
