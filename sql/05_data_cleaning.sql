/*
  05_data_cleaning.sql
  Builds the complaints_clean view: every row and column of the raw complaints table, plus calculated
  columns that harmonize renamed labels. The raw table is never modified.

  Run after: 03_load_data.py (data loaded) and 04_validate_load.sql (evidence for each rule below).
  Rerunnable: drops and recreates the view; no data is lost.

  Calculated columns:
    product_group         21 product labels -> 9 consistent groups (Apr 2017 and Aug 2023 relabelings)
    outcome_group         company responses -> Relief / No relief / Untimely / In progress / Unknown
    days_to_send          days from CFPB receipt to company; early -1 day offset corrected to 0
    mortgage_issue_group  mortgage issues -> 6 groups (Apr 2017 relabeling)
    mortgage_stage        mortgage issues -> Servicing / Origination / Credit reporting / Other

  Note: mortgage_issue_group and mortgage_stage are only meaningful for mortgage rows. Always filter
  with WHERE product_group = 'Mortgage' when using them (non-mortgage rows fall into 'Credit reporting').
*/


-- ===== BUILD VIEW =====

DROP VIEW IF EXISTS complaints_clean;

CREATE VIEW complaints_clean AS
SELECT *,
    -- Product groups: combines labels renamed in Apr 2017 and Aug 2023
    -- (evidence in 04: product label date ranges and credit card gap check)
    CASE
        WHEN product IN ('Bank account or service', 'Checking or savings account')
            THEN 'Checking or savings account'
        WHEN product IN ('Credit reporting',
                         'Credit reporting, credit repair services, or other personal consumer reports',
                         'Credit reporting or other personal consumer reports')
            THEN 'Credit reporting'
        WHEN product IN ('Credit card', 'Prepaid card', 'Credit card or prepaid card')
            THEN 'Credit card or prepaid card'
        WHEN product IN ('Consumer Loan', 'Vehicle loan or lease', 'Payday loan',
                         'Payday loan, title loan, or personal loan',
                         'Payday loan, title loan, personal loan, or advance loan')
            THEN 'Consumer loans'
        WHEN product IN ('Money transfers', 'Virtual currency',
                         'Money transfer, virtual currency, or money service')
            THEN 'Money transfer or service'
        WHEN product IN ('Other financial service', 'Debt or credit management')
            THEN 'Other'
        ELSE product   -- Mortgage, Debt collection, Student loan unchanged
    END AS product_group,

    -- Outcome groups: legacy labels ("Closed with relief" and "Closed without relief" 2011-2012,
    -- "Closed" to Apr 2017) mapped to current meaning (evidence in 04: response label date ranges)
    CASE
        WHEN company_response_to_consumer IN ('Closed with monetary relief',
                                              'Closed with non-monetary relief',
                                              'Closed with relief')
            THEN 'Relief'
        WHEN company_response_to_consumer IN ('Closed with explanation',
                                              'Closed without relief',
                                              'Closed')
            THEN 'No relief'
        WHEN company_response_to_consumer = 'Untimely response' THEN 'Untimely'
        WHEN company_response_to_consumer = 'In progress'       THEN 'In progress'
        ELSE 'Unknown'   -- 21 NULL responses
    END AS outcome_group,

    -- Days from CFPB receipt to company. 7,050 early complaints (2011-12 to 2014-04) are offset by
    -- exactly -1 day, a consistent recording quirk; treated as same-day (evidence in 04: date logic checks)
    CASE
        WHEN date_sent_to_company - date_received = -1 AND date_received < '2014-05-01'
            THEN 0
        WHEN date_sent_to_company >= date_received
            THEN date_sent_to_company - date_received
        ELSE NULL
    END AS days_to_send,

    -- Mortgage issue groups: harmonizes the Apr 2017 issue relabeling (evidence in 04: mortgage issue
    -- date ranges). Old-to-new mapping is approximate; mark Apr 2017 as a break in trend charts.
    CASE
        WHEN issue IN ('Struggling to pay mortgage',
                       'Loan modification,collection,foreclosure')
            THEN 'Struggling to pay'
        WHEN issue IN ('Trouble during payment process',
                       'Loan servicing, payments, escrow account')
            THEN 'Payment process'
        WHEN issue IN ('Applying for a mortgage or refinancing an existing mortgage',
                       'Application, originator, mortgage broker',
                       'Credit decision / Underwriting')
            THEN 'Applying or refinancing'
        WHEN issue IN ('Closing on a mortgage', 'Settlement process and costs')
            THEN 'Closing'
        WHEN issue = 'Other'
            THEN 'Other'
        ELSE 'Credit reporting'   -- servicer credit-reporting issues (8 labels, incl. Aug 2023 rename)
    END AS mortgage_issue_group,

    -- Loan lifecycle stage for mortgage complaints
    CASE
        WHEN issue IN ('Struggling to pay mortgage', 'Loan modification,collection,foreclosure',
                       'Trouble during payment process', 'Loan servicing, payments, escrow account')
            THEN 'Servicing'
        WHEN issue IN ('Applying for a mortgage or refinancing an existing mortgage',
                       'Application, originator, mortgage broker', 'Credit decision / Underwriting',
                       'Closing on a mortgage', 'Settlement process and costs')
            THEN 'Origination'
        WHEN issue = 'Other' THEN 'Other'
        ELSE 'Credit reporting'
    END AS mortgage_stage
FROM complaints;


-- ===== POST-CLEANING CHECKS =====

-- Total row count: the view must not lose or add rows
SELECT COUNT(*) FROM complaints_clean;
/* Result: 18,216,229 (matches the raw complaints table) */

-- Product groups: each group must equal the sum of its source labels
SELECT product_group, COUNT(*) AS complaints
FROM complaints_clean
GROUP BY product_group
ORDER BY complaints DESC;
/* Result:
     Credit reporting               14,925,142    = 140,426 + 2,163,770 + 12,620,946
     Debt collection                 1,207,113    (unchanged)
     Credit card or prepaid card       578,813    = 348,946 + 23,511 + 206,356
     Checking or savings account       487,134    = 86,198 + 400,936
     Mortgage                          462,258    (unchanged)
     Consumer loans                    211,036    = 31,559 + 104,347 + 5,528 + 30,614 + 38,988
     Money transfer or service         198,782    = 5,354 + 18 + 193,410
     Student loan                      134,421    (unchanged)
     Other                              11,530    = 1,056 + 10,474
   Verified: 21 labels -> 9 groups; total 18,216,229. */

-- Outcome groups: every response value must land in the intended group
SELECT outcome_group, company_response_to_consumer, COUNT(*)
FROM complaints_clean
GROUP BY outcome_group, company_response_to_consumer
ORDER BY outcome_group, COUNT(*) DESC;
/* Result:
     In progress    In progress                          624,074
     No relief      Closed with explanation           11,185,974
     No relief      Closed without relief                 17,867
     No relief      Closed                                17,611
     Relief         Closed with non-monetary relief    6,110,023
     Relief         Closed with monetary relief          220,866
     Relief         Closed with relief                     5,304
     Unknown        NULL                                      21
     Untimely       Untimely response                     34,489
   Verified: Relief 6,336,193; No relief 11,221,452; In progress 624,074; Untimely 34,489; Unknown 21. */

-- days_to_send: the 7,050 early offsets must become 0, leaving no NULLs
SELECT days_to_send, COUNT(*)
FROM complaints_clean
WHERE days_to_send IS NULL OR days_to_send = 0
GROUP BY days_to_send;
/* Expected: no NULL row; 0 = 17,102,483 (17,095,433 same-day + 7,050 corrected).
   Result: TODO - confirm. */

-- Mortgage issue groups and stages: totals must match the source issue labels
SELECT mortgage_stage, mortgage_issue_group, COUNT(*)
FROM complaints_clean
WHERE product_group = 'Mortgage'
GROUP BY mortgage_stage, mortgage_issue_group
ORDER BY mortgage_stage, COUNT(*) DESC;
/* Result:
     Credit reporting    Credit reporting             9,583
     Origination         Applying or refinancing     51,755    = 28,891 + 17,215 + 5,649
     Origination         Closing                     28,063    = 19,129 + 8,934
     Other               Other                        5,426
     Servicing           Payment process            191,240    = 113,932 + 77,308
     Servicing           Struggling to pay          176,191    = 63,897 + 112,294
   Verified stage totals: Servicing 367,431; Origination 79,818; Credit reporting 9,583; Other 5,426
   (sum 462,258). */
