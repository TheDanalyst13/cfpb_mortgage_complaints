# Process log: CFPB mortgage complaints analysis

A running record of what was done, what was found, and why each decision was made.
Newest entries go at the bottom of the log. Evidence for each decision is recorded in the SQL file named in brackets.

---

## Key decisions at a glance

| Decision | Reason | Where |
|---|---|---|
| Load all products, not just mortgage | Needed to compare mortgage against other products | `02`, `03` |
| Table structure defined in SQL, data loaded by Python | Control over column types; pandas only appends | `02`, `03` |
| ZIP code stored as text | Keeps leading zeros | `02` |
| Raw `complaints` table never modified; all cleaning in views | Raw data always matches the source file; cleaning rules can be changed without reloading | `05` |
| 21 product labels → 9 product groups | CFPB relabeled products in Apr 2017 and Aug 2023 | `04`, `05` |
| Legacy response labels mapped to Relief / No relief | Response categories changed in 2012 and Apr 2017 | `04`, `05` |
| 7,050 records with a -1 day gap treated as same-day | Consistent early-period offset (2011–2014), not random error | `04`, `05` |
| Mortgage issues regrouped into 6 groups and 4 lifecycle stages | Mortgage issues relabeled in Apr 2017 | `04`, `05` |
| Trend analyses use 2012–2025 | 2011 and 2026 are partial years | `06` |
| Outcome metrics use 2012–2025 | 2026 outcomes are incomplete (624,074 complaints still open, almost all from 2026) | `04`, `06` |
| Relief rate = Relief ÷ (Relief + No relief) | Open and unanswered complaints have no outcome to judge | `06` |
| Late-response rate from `timely_response`; non-response rate from "Untimely response" | The two fields agree and measure different failures | `04`, `06` |
| Sub-issue analysis limited to 2023-08-25 onward | Mortgage sub-issues were not recorded before the Aug 2023 relabeling | `04`, `06` |

---

## 2026-11-25 — Project setup and schema

- Set up the project: one uv environment, PostgreSQL running in Ubuntu (WSL), database `cfpb`, password kept in `.env` (ignored by Git).
- Explored a sample of the source CSV (about 5 GB). It has **15 columns**. This download does not include the consumer narrative, consumer consent, or consumer disputed fields; none are needed for this analysis.
- **Decision:** load every product, not just mortgage, so mortgage can be compared with other products. Mortgage is available as a view.
- **Decision:** define the table structure in SQL (`02_create_tables.sql`) and use Python only to load data, so column types are chosen deliberately:
  - `complaint_id` as the primary key (blocks duplicates)
  - `zip_code` as text (keeps leading zeros and masked values)
  - both date columns as `DATE`

## 2026-11-29 — Source file check and load script

- Counted the source CSV without loading it fully: **18,216,229 rows and 18,216,229 unique complaint IDs**, so there are no duplicates.
- Wrote `03_load_data.py`: reads the CSV in 100,000-row chunks to limit memory use, standardizes column names to match the schema, and appends to the existing table. Two safety checks: stop if the CSV is missing, and stop if the table already has data.

## 2026-11-30 — Load and first validation

- Loaded **18,216,229 rows in 47.4 minutes** (pandas `to_sql`). 



- **Verified:** source CSV rows = database rows (18,216,229).
- Mortgage complaints: **462,258** (about 2.5% of the total).
- Date range: **2011-12-01 to 2026-10-06**. 2011 (one month) and 2026 (about nine months) are partial years.
- NULL check: no NULLs in key columns (date received, company, timely response). Optional fields such as tags, sub-product, sub-issue and company public response are NULL where expected. Results: `results/profiling_nulls_by_product.csv`.
- Confirmed that mortgage uses a single product label ("Mortgage"), so nothing is missed.
- **Finding:** product labels show two CFPB relabelings, around **2017-04-21/24** and **2023-08-24/25**. Nearly every label starts or ends on one of those dates. Results: `results/profiling_product_labels.csv`.
- **Decision:** do all cleaning in SQL views on top of the raw table, not in pandas. The data is already in PostgreSQL, and views keep the raw data untouched.

## 2026-12-01 — Product groups

- Combined **21 product labels into 9 product groups** in the `complaints_clean` view (`product_group`):
  - Checking or savings account (2 labels), Credit reporting (3), Credit card or prepaid card (3), Consumer loans (5), Money transfer or service (3), Other (2)
  - Mortgage, Debt collection and Student loan unchanged
- **Verified:** the view still has 18,216,229 rows, and every group equals the sum of its source labels.
- Mortgage ranks **5th of 9** groups, close in size to checking/savings (487,134) and credit cards (578,813). Those two become the peer products for later comparisons.

## 2026-12-02 — Project cleanup, responses, and dates

- Added an index on `product` (`03b_create_indexes.sql`), built after the load because that's faster than updating it during the load.
- Cleaned up the project structure: removed a nested uv project created by mistake; one `pyproject.toml`; Python code in `scripts/`.
- Started version control with Git; first commits made.
- Moved the source CSV to an external drive after verifying the load.
- **Company responses:**
  - "Closed with relief" and "Closed without relief" were used only in 2011–2012; "Closed" was used until Apr 2017.
  - **Decision:** legacy labels mapped into `outcome_group` (Relief / No relief / Untimely / In progress / Unknown). The 21 NULL responses become Unknown.
  - Verified totals: Relief 6,336,193; No relief 11,221,452; In progress 624,074; Untimely 34,489; Unknown 21.
- **In-progress complaints:** 99.95% were received in 2026, so they are normal open cases, not an old backlog.
  - **Decision:** exclude 2026 from outcome metrics.
- **Timeliness:** `timely_response` holds only Yes (18,105,674) and No (110,555). All 34,489 "Untimely response" complaints are marked No, so the two fields agree. The other 76,066 late complaints were still closed.
  - **Decision:** late-response rate uses `timely_response`; non-response rate uses "Untimely response".
- **Dates:** 7,050 complaints were sent to the company one day *before* they were received, all between 2011-12 and 2014-04.
  - **Decision:** a consistent early-period recording offset, treated as same-day (0 days) in `days_to_send`.
  - 93.8% of complaints reach the company the same day. `days_to_send` measures CFPB routing, not company resolution time; the dataset has no resolution date.

## 2026-12-07 — Credit card check and first analyses

- Confirmed the credit card grouping: "Credit card" has no complaints from 2018 to 2022, while "Credit card or prepaid card" covers 2017–2023. 2023 has both because of the Aug 2023 relabeling.
- Started `06_analysis.sql`: Analysis 1 (mortgage vs. all other products) and Analysis 2 (mortgage vs. each product group).

## 2026-12-08 — Analyses 3–5, company profiling, file cleanup

**Analysis 3: volume over time (2012–2025)**
- Total complaints grew about 75 times (72,368 in 2012 to 5,442,953 in 2025), driven almost entirely by credit reporting, which rose from 2.6% to 88.4% of complaints.
- Mortgage was the largest product group from 2012 to 2015 (52.7% in 2012). Its share fell **every year** to 0.5% in 2025, even in years when mortgage counts rose. The falling share reflects credit reporting's growth, not fewer mortgage complaints; mortgage volume has held near 21,000–27,000 a year since 2018.

**Mortgage issues: cleaning**
- Mortgage issues were relabeled in Apr 2017: all six original issues end on 2017-04-21/22, and their replacements start on 2017-04-21/24.
- **Decision:** added `mortgage_issue_group` (6 groups) and `mortgage_stage` (Servicing / Origination / Credit reporting / Other) to `complaints_clean`. The old-to-new mapping is approximate, so Apr 2017 is marked as a break in trend charts.
- **Verified** stage totals: Servicing 367,431; Origination 79,818; Credit reporting 9,583; Other 5,426 (sum 462,258).

**Analysis 4: what mortgage customers complain about**
- **79.5% of mortgage complaints concern servicing** (payment process 41.4%, struggling to pay 38.1%), not getting the loan.
- Sub-issues exist only from the Aug 2023 relabeling onward (0% coverage before 2023, 100% from 2024).
  - **Decision:** sub-issue analysis limited to 2023-08-25 onward (74,909 complaints).
- **Communication failures** ("Trying to communicate with the company to fix an issue…") are the top sub-issue in 3 of 4 servicing and origination groups, and second in payment process (behind escrow, taxes, or insurance at 31.9%). Among borrowers in hardship, **42.3%** complain about reaching the servicer — more than about foreclosure itself.
- Issue mix over time follows industry events: struggling to pay was 58–59% in 2012–2013 (foreclosure-crisis aftermath) and reached its lowest count in 2020 (5,204), consistent with forbearance protections. Origination complaints peaked in 2020–2021 (refinance wave). Payment-process complaints held steady at about 11,000–13,000 a year from 2014 to 2025.
- The Apr 2017 relabeling caused no visible break (payment process 41.1% → 41.9% → 46.5% across 2016–2018), which supports the issue mapping.

**Analysis 5: company responses (2012–2025)**
- Pre-check: mortgage outcomes are complete for 2024–2025 (0% open); 6.0% of 2026 mortgage complaints are still open. Open shares differ by product, which confirms the 2012–2025 window.
- **Mortgage has the lowest relief rate of any product group: 7.9%** (tied with student loans), compared with credit cards at 32.8% and checking at 22.2%. Mortgage complaints are also answered late more often (1.76%) and go unanswered 3–4 times as often (0.20%) as complaints about those peers.
- By issue: relief follows what can be corrected (more monetary relief for origination and payment errors; mostly non-monetary relief for hardship cases), but even the highest mortgage rate (11.0%) is far below credit cards. **The low rate is not explained by the issue mix.**
- Over time: mortgage relief fell to its lowest level in 2023–2025 (about 4.5–4.9%), and non-response rose from 0.11% (2023) to 0.29% (2024) to 0.60% (2025).
- Peer check: the 2012–2014 decline happened for all products (context only). **Since 2023, mortgage has diverged from its peers:** mortgage relief fell while credit card relief rose, and mortgage non-response rose a year earlier and far faster (6–7 times the peer rate by 2025).

**Analysis 6 preparation: company names**
- The top 50 companies account for 85% of mortgage complaints.
- Rename candidates identified from date handoffs: Nationstar → Mr. Cooper; Selene Finance → Selene Holdings; SunTrust and BB&T → Truist.
- Rocket completed its acquisition of Mr. Cooper in October 2025, which explains why Mr. Cooper complaints stop in March 2026.
- Rocket Mortgage's complaints start in 2011, before that brand existed, so the CFPB appears to apply some current company names to older complaints.
- **Decision:** combine renames; keep acquisitions separate. A company mapping table is planned for Analysis 6.

**Code cleanup**
- Standardized comments across all SQL and Python files: a file header, section headers, a Question / Window / Output block above each analysis query, and a Result / Decision block below each check.
- Fixed `02_create_tables.sql` so it drops `complaints_clean` before the table (otherwise a rebuild would fail).

---

## Open items

- [ ] Analysis 6: company mapping table and servicer comparison (2023–2025, rates not counts, minimum volume threshold)
- [ ] Analysis 7: geography (optional)
- [ ] Draft findings and recommendations
- [ ] README
- [ ] Push to GitHub
- [ ] Tableau Public dashboard
