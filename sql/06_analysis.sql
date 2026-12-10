/*
  06_analysis.sql
  Business questions answered from complaints_clean (built in 05_data_cleaning.sql).

  Conventions:
    - Volume questions use all years (2011-12-01 to 2026-10-06).
    - Trend questions use full years only: 2012-2025 (2011 and 2026 are partial).
    - Outcome questions (relief, late response, non-response) use 2012-2025 (2026 outcomes incomplete).
    - Relief rate = Relief / (Relief + No relief), i.e. resolved complaints only.
    - Each query's output is saved to results/ under the file name shown in its header.
*/


-- ===== ANALYSIS 1: MORTGAGE VS. ALL OTHER PRODUCTS =====

/*
  Question: How do mortgage complaints compare to all other products combined?
  Why it matters: sets the scale of mortgage complaints within the full dataset.
  Window: all years (volume only).
  Output: results/01_mortgage_vs_other.csv
*/
SELECT
    CASE WHEN product_group = 'Mortgage' THEN 'Mortgage' ELSE 'All other products' END AS category,
    COUNT(*) AS complaints,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_total
FROM complaints_clean
GROUP BY category
ORDER BY complaints DESC;
/* Result:
     All other products    17,753,971    97.5%
     Mortgage                 462,258     2.5%
   Finding: mortgage is a small slice of all complaints; credit reporting dominates the dataset (see Analysis 2),
   so comparisons below use rates and shares, not raw counts. */


-- ===== ANALYSIS 2: MORTGAGE VS. EACH PRODUCT GROUP =====

/*
  Question: Where does mortgage rank among the 9 product groups?
  Why it matters: identifies comparable peer products for later analyses.
  Window: all years (volume only).
  Output: results/02_product_group_comparison.csv
*/
SELECT
    product_group,
    COUNT(*) AS complaints,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_total
FROM complaints_clean
GROUP BY product_group
ORDER BY pct_of_total DESC;
/* Result:
     Credit reporting               14,925,142    81.9%
     Debt collection                 1,207,113     6.6%
     Credit card or prepaid card       578,813     3.2%
     Checking or savings account       487,134     2.7%
     Mortgage                          462,258     2.5%
     Consumer loans                    211,036     1.2%
     Money transfer or service         198,782     1.1%
     Student loan                      134,421     0.7%
     Other                              11,530     0.1%
   Finding: mortgage ranks 5th of 9. Credit cards and checking/savings are similar in size and are also
   bank-regulated, so they serve as peer products in Analysis 5. */


-- ===== ANALYSIS 3: COMPLAINT VOLUME OVER TIME =====

/*
  Question: How has complaint volume changed over time, and how has mortgage's share shifted?
  Window: 2012-2025 (full years only).
  Output: results/03_yearly_trend_by_product.csv
*/
SELECT EXTRACT(YEAR FROM date_received) AS year_received,
       product_group,
       COUNT(*) AS complaints,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY EXTRACT(YEAR FROM date_received)), 1) AS pct_of_year
FROM complaints_clean
WHERE date_received >= '2012-01-01' AND date_received < '2026-01-01'
GROUP BY year_received, product_group
ORDER BY year_received, pct_of_year DESC;
/* Result:
     Total complaints:  72,368 (2012) -> 5,442,953 (2025), about 75x growth
     Credit reporting:  1,873 / 2.6% (2012) -> 4,810,298 / 88.4% (2025); roughly doubled each year 2023-2025
                        (1,046,869 -> 2,365,586 -> 4,810,298)
     Mortgage:          largest product group 2012-2015 (52.7% in 2012); overtaken by credit reporting in 2016;
                        0.5% of complaints by 2025
     Debt collection:   first appears in 2013 (complaints accepted from mid-2013)
   Finding: the dataset's growth is driven almost entirely by credit reporting, so every other product's share
   falls even where its own volume is flat or rising. Mortgage counts stay near 21,000-27,000 a year from
   2018 on, while its share drops from 9.6% to 0.5%. */

/*
  Question (3b): Mortgage vs. all other products by year.
  Window: 2012-2025 (full years only).
  Output: results/03b_mortgage_share_by_year.csv
*/
SELECT EXTRACT(YEAR FROM date_received) AS year_received,
       COUNT(*) FILTER (WHERE product_group = 'Mortgage')  AS mortgage,
       COUNT(*) FILTER (WHERE product_group <> 'Mortgage') AS all_other,
       ROUND(100.0 * COUNT(*) FILTER (WHERE product_group = 'Mortgage') / COUNT(*), 1) AS mortgage_pct
FROM complaints_clean
WHERE date_received >= '2012-01-01' AND date_received < '2026-01-01'
GROUP BY year_received
ORDER BY year_received;
/* Result:
     mortgage_pct: 52.7% (2012) -> 45.6% -> 28.1% -> 25.2% -> 21.7% (2016) -> 12.6% -> 9.6% -> 8.2%
                   -> 5.5% (2020) -> 5.3% -> 2.9% -> 1.8% -> 0.8% -> 0.5% (2025)
     Mortgage counts peak in 2013 (49,398) and hold near 21,000-27,000 a year from 2018 on.
   Finding: mortgage share falls every year from 2012 to 2025, even in years when mortgage counts rose
   (2020, 2021, 2025). The decline in share reflects credit reporting's growth, not fewer mortgage complaints. */


-- ===== ANALYSIS 4: WHAT MORTGAGE CUSTOMERS COMPLAIN ABOUT =====

/*
  Question: What do mortgage customers complain about?
  Uses mortgage_stage and mortgage_issue_group (05), which harmonize the Apr 2017 issue relabeling.
  Window: all years.
  Output: results/04_mortgage_issues.csv
*/
SELECT mortgage_stage,
       mortgage_issue_group,
       COUNT(*) AS complaints,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_mortgage
FROM complaints_clean
WHERE product_group = 'Mortgage'
GROUP BY mortgage_stage, mortgage_issue_group
ORDER BY complaints DESC;
/* Result:
     Servicing          Payment process            191,240    41.4%
     Servicing          Struggling to pay          176,191    38.1%
     Origination        Applying or refinancing     51,755    11.2%
     Origination        Closing                     28,063     6.1%
     Credit reporting   Credit reporting             9,583     2.1%
     Other              Other                        5,426     1.2%
   Finding: 79.5% of mortgage complaints concern servicing (after the loan closes), not origination. */

/*
  Question (4b): What drives each mortgage issue?
  Window: 2023-08-25 onward. Mortgage sub-issues were not recorded before the Aug 2023 relabeling
          (coverage check in 04). Includes 2026: this measures the issue mix, not outcomes.
  Shares are within each issue group, among complaints with a sub-issue.
  Output: results/04b_mortgage_issue_subissue.csv
*/
SELECT mortgage_stage,
       mortgage_issue_group,
       sub_issue,
       COUNT(*) AS complaints,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY mortgage_issue_group), 1) AS pct_of_issue
FROM complaints_clean
WHERE product_group = 'Mortgage'
  AND date_received >= '2023-08-25'
  AND sub_issue IS NOT NULL
GROUP BY mortgage_stage, mortgage_issue_group, sub_issue
ORDER BY mortgage_stage, mortgage_issue_group, complaints DESC;
/* Result ("Trying to communicate with the company..." sub-issue):
     Struggling to pay          8,510    42.3%    1st
     Closing                    1,549    25.9%    1st
     Payment process           10,570    25.9%    2nd (behind escrow, taxes, or insurance: 13,030, 31.9%)
     Applying or refinancing    1,836    23.0%    1st
   Credit reporting: "Account status incorrect" leads (1,301, 32.2%).
   Finding: communication failures are the top sub-issue in 3 of 4 servicing/origination groups.
   Among borrowers in hardship, more complain about reaching the servicer (8,510) than about
   foreclosure itself (4,324). Covers about three years (late 2023 to 2026). */

/*
  Question (4c): How has the mortgage issue mix shifted by year?
  Window: 2012-2025 (full years only).
  Output: results/04c_mortgage_issues_by_year.csv
*/
SELECT EXTRACT(YEAR FROM date_received) AS year_received,
       mortgage_issue_group,
       COUNT(*) AS complaints,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY EXTRACT(YEAR FROM date_received)), 1) AS pct_of_year
FROM complaints_clean
WHERE product_group = 'Mortgage'
  AND date_received >= '2012-01-01' AND date_received < '2026-01-01'
GROUP BY year_received, mortgage_issue_group
ORDER BY year_received, pct_of_year DESC;
/* Result:
     Struggling to pay: 58-59% in 2012-2013 (29,138 in 2013); lowest count in 2020 (5,204);
                        5,600-6,100 a year in 2022-2025.
     Payment process:   overtakes struggling to pay in 2016; steady at about 11,000-13,000 a year
                        from 2014 to 2025, rising to 51-55% of complaints as other issues shrank.
     Applying/closing:  peak in 2020-2021 (applying 17-19%, closing 10-11%), then fall back in 2022.
     Credit reporting:  appears from 2017 only (issue labels created then).
   Finding: the issue mix follows the foreclosure-crisis tail, 2020 forbearance and the 2020-2021 refinance
   wave, while payment-process complaints stay constant. The Apr 2017 relabeling causes no visible break
   (payment process 41.1% -> 41.9% -> 46.5% across 2016-2018). */


-- ===== ANALYSIS 5: RESPONSE OUTCOMES VS. OTHER PRODUCTS =====

/*
  Pre-check: are recent mortgage outcomes complete? (sets the 2012-2025 window for Analysis 5)
*/
SELECT EXTRACT(YEAR FROM date_received) AS year_received,
       COUNT(*) AS complaints,
       COUNT(*) FILTER (WHERE outcome_group = 'In progress') AS in_progress,
       ROUND(100.0 * COUNT(*) FILTER (WHERE outcome_group = 'In progress') / COUNT(*), 1) AS pct_open
FROM complaints_clean
WHERE product_group = 'Mortgage'
  AND date_received >= '2024-01-01'
GROUP BY year_received
ORDER BY year_received;
/* Result:
     2024    21,438 complaints        0 open    0.0%
     2025    24,697 complaints        0 open    0.0%
     2026    25,492 complaints    1,537 open    6.0%
   Decision: 2024-2025 mortgage outcomes are complete. Open shares differ by product, so 2026 is excluded
   from all outcome metrics (relief, late response, non-response). */

/*
  Question: How do company responses to mortgage complaints compare to other products?
  Window: 2012-2025.
  Output: results/05_outcomes_by_product.csv
*/
SELECT product_group,
       COUNT(*) AS complaints,
       ROUND(100.0 * COUNT(*) FILTER (WHERE outcome_group = 'Relief')
             / NULLIF(COUNT(*) FILTER (WHERE outcome_group IN ('Relief', 'No relief')), 0), 1) AS relief_rate,
       ROUND(100.0 * COUNT(*) FILTER (WHERE timely_response = 'No') / COUNT(*), 2) AS late_response_rate,
       ROUND(100.0 * COUNT(*) FILTER (WHERE outcome_group = 'Untimely') / COUNT(*), 2) AS non_response_rate
FROM complaints_clean
WHERE date_received >= '2012-01-01' AND date_received < '2026-01-01'
GROUP BY product_group
ORDER BY relief_rate DESC;
/* Result (relief / late / non-response):
     Credit reporting               43.8%    0.17%    0.05%
     Credit card or prepaid card    32.8%    0.94%    0.06%
     Checking or savings account    22.2%    1.33%    0.05%
     Debt collection                19.8%    3.51%    0.78%
     Other                          14.6%    8.83%    3.54%
     Consumer loans                 10.5%    3.34%    0.76%
     Money transfer or service       9.2%    1.63%    0.20%
     Mortgage                        7.9%    1.76%    0.20%
     Student loan                    7.9%    7.89%    3.25%
   Finding: mortgage has the lowest relief rate (tied with student loans), about a quarter of the credit card
   rate. Against its bank peers it is also late more often and unanswered 3-4x as often.
   Caveat: low relief does not by itself mean poor servicing; many mortgage complaints concern rule-based
   decisions where "closed with explanation" can be correct (see 5b). */

/*
  Question (5b): Which mortgage issues end in relief?
  Window: 2012-2025.
  Monetary/non-monetary columns exclude the legacy untyped "Closed with relief" label (2011-2012),
  so they can sum to slightly less than relief_rate.
  Output: results/05b_mortgage_outcomes_by_issue.csv
*/
SELECT mortgage_stage,
       mortgage_issue_group,
       COUNT(*) FILTER (WHERE outcome_group IN ('Relief', 'No relief')) AS resolved,
       ROUND(100.0 * COUNT(*) FILTER (WHERE outcome_group = 'Relief')
             / NULLIF(COUNT(*) FILTER (WHERE outcome_group IN ('Relief', 'No relief')), 0), 1) AS relief_rate,
       ROUND(100.0 * COUNT(*) FILTER (WHERE company_response_to_consumer = 'Closed with monetary relief')
             / NULLIF(COUNT(*) FILTER (WHERE outcome_group IN ('Relief', 'No relief')), 0), 1) AS monetary_rate,
       ROUND(100.0 * COUNT(*) FILTER (WHERE company_response_to_consumer = 'Closed with non-monetary relief')
             / NULLIF(COUNT(*) FILTER (WHERE outcome_group IN ('Relief', 'No relief')), 0), 1) AS non_monetary_rate,
       ROUND(100.0 * COUNT(*) FILTER (WHERE timely_response = 'No') / COUNT(*), 2) AS late_response_rate
FROM complaints_clean
WHERE product_group = 'Mortgage'
  AND date_received >= '2012-01-01' AND date_received < '2026-01-01'
GROUP BY mortgage_stage, mortgage_issue_group
ORDER BY relief_rate DESC;
/* Result (relief / monetary / non-monetary / late):
     Applying or refinancing    11.0%    6.6%    4.0%    2.94%
     Closing                    11.0%    6.6%    4.2%    3.07%
     Payment process             8.1%    3.5%    4.2%    1.48%
     Credit reporting            7.0%    0.7%    6.2%    0.95%
     Struggling to pay           6.4%    0.8%    5.3%    1.54%
     Other                       5.0%    0.1%    4.7%    1.90%
   Finding: relief follows what can be corrected (refunds for origination and payment errors; procedural
   relief in hardship cases), but even the highest mortgage rate (11.0%) is far below credit cards (32.8%),
   so the low overall rate is not explained by the issue mix. Origination complaints run late about twice
   as often as servicing complaints. */

/*
  Question (5c): Has mortgage complaint handling improved over time?
  Window: 2012-2025.
  Output: results/05c_mortgage_outcomes_by_year.csv
*/
SELECT EXTRACT(YEAR FROM date_received) AS year_received,
       COUNT(*) AS complaints,
       ROUND(100.0 * COUNT(*) FILTER (WHERE outcome_group = 'Relief')
             / NULLIF(COUNT(*) FILTER (WHERE outcome_group IN ('Relief', 'No relief')), 0), 1) AS relief_rate,
       ROUND(100.0 * COUNT(*) FILTER (WHERE timely_response = 'No') / COUNT(*), 2) AS late_response_rate,
       ROUND(100.0 * COUNT(*) FILTER (WHERE outcome_group = 'Untimely') / COUNT(*), 2) AS non_response_rate
FROM complaints_clean
WHERE product_group = 'Mortgage'
  AND date_received >= '2012-01-01' AND date_received < '2026-01-01'
GROUP BY year_received
ORDER BY year_received;
/* Result:
     Relief rate:   16.8% (2012) -> 6-8% (2014-2022) -> 4.5-4.9% (2023-2025, lowest period)
     Late response: 4.65% (2012), then about 1-2% every year
     Non-response:  0.11% (2023) -> 0.29% (2024) -> 0.60% (2025, highest since 2012)
   Finding: relief has fallen to its lowest level and non-response has more than doubled two years running.
   See 5d for whether this is mortgage-specific. */

/*
  Question (5d): Is the recent decline mortgage-specific? Peer comparison by year.
  Window: 2012-2025.
  Output: results/05d_outcomes_by_year_peers.csv
*/
SELECT EXTRACT(YEAR FROM date_received) AS year_received,
       product_group,
       ROUND(100.0 * COUNT(*) FILTER (WHERE outcome_group = 'Relief')
             / NULLIF(COUNT(*) FILTER (WHERE outcome_group IN ('Relief', 'No relief')), 0), 1) AS relief_rate,
       ROUND(100.0 * COUNT(*) FILTER (WHERE outcome_group = 'Untimely') / COUNT(*), 2) AS non_response_rate
FROM complaints_clean
WHERE product_group IN ('Mortgage', 'Credit card or prepaid card', 'Checking or savings account')
  AND date_received >= '2012-01-01' AND date_received < '2026-01-01'
GROUP BY year_received, product_group
ORDER BY product_group, year_received;
/* Result:
     2012-2014: relief fell for all three products (early CFPB period) - context, not a mortgage finding.
     2023:      mortgage relief fell 6.7% -> 4.8% while credit cards rose 31.0% -> 35.9% and checking held
                at about 20-22%. Gap vs. cards widened from about 1/5 (2022) to about 1/8 (2024).
     Non-response 2023 / 2024 / 2025:
                Mortgage       0.11%   0.29%   0.60%
                Credit card    0.03%   0.04%   0.08%
                Checking       0.03%   0.04%   0.10%
     2025:      relief fell for all three, so 2025 changes may be dataset-wide.
   Finding: since 2023, mortgage has diverged from peer products - lower relief, and non-response rising
   earlier and far faster (6-7x peers by 2025, up from 3-4x in 2023). Leads into Analysis 6
   (which servicers drive the rise). */
