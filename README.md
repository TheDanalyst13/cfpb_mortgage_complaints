# Mortgage Servicing Complaints: CFPB Analysis
 
An analysis of 18.2 million consumer complaints submitted to the Consumer Financial Protection Bureau (CFPB), comparing mortgage complaints with other financial products and identifying what drives them, written from a mortgage servicing operations perspective.
 
**Tools:** PostgreSQL · Python (pandas, SQLAlchemy) · uv · Git · Tableau Public (planned)
**Interactive dashboard:** [Mortgage Servicing Complaints on Tableau Public](https://public.tableau.com/views/MortgageServicingComplaintsCFPBAnalysis/CFPBMortgageComplaints)
 
---
 
## Business question
 
Where do mortgage complaints come from, how are they resolved compared with other banking products, and what could a servicing operation do to reduce them?
 
---
 
## Key findings
 
Full findings, evidence and recommendations: [docs/findings.md](docs/findings.md)
 
1. **Mortgage complaints are a servicing problem, not an origination problem.** 79.5% of mortgage complaints arise after the loan closes (payment process 41.4%, struggling to pay 38.1%). Escrow, taxes, or insurance is the largest payment-process sub-issue (31.9%).
2. **Communication breakdowns drive complaints, especially for borrowers in hardship.** Communication is the top sub-issue in 3 of 4 servicing and origination issue groups. More hardship borrowers complain about reaching their servicer (8,510) than about foreclosure itself (4,324).
3. **Payment-process complaints are a steady baseline that market cycles don't change.** They held at about 11,000–13,000 a year from 2014 to 2025, while hardship and origination complaints rose and fell with the foreclosure-crisis aftermath, forbearance and the refinance wave.
4. **Mortgage complaints rarely end in relief, and the issue mix doesn't explain it.** Resolved mortgage complaints end in relief 7.9% of the time, compared with 32.8% for credit cards and 22.2% for checking accounts. Even the highest-relief mortgage issue (11.0%) is far below these peers.
5. **Since 2023, mortgage complaint handling has diverged from other banking products.** Mortgage relief fell to about 4.5–4.9% while credit card relief rose, and the share of mortgage complaints with no company response rose from 0.11% to 0.60% (2023–2025), 6–7 times the peer rate.
 
**Recommendations in brief:** earlier, plainer escrow communication with targeted outreach for large payment changes; a capped-handoff team model for hardship cases with regular status updates; dedicated payment-process capacity with cross-trained staff for hardship surges; reviewing "closed with explanation" cases to close communication gaps; and monitoring complaint non-response against a peer benchmark, especially around servicing transfers.
 
---
 
## Data
 
| | |
|---|---|
| Source | [CFPB Consumer Complaint Database](https://www.consumerfinance.gov/data-research/consumer-complaints/) |
| Coverage | 2011-12-01 to 2026-10-06 |
| Downloaded | 2026-10-06 |
| Rows | 18,216,229 (all products); 462,258 mortgage |
| Columns | 15 (this download does not include the consumer narrative, consent or disputed fields) |
| Size | About 5 GB CSV (not included in this repository) |
 
The CFPB database updates daily, so a new download will have more rows than the version analyzed here.
 
---
 
## Project structure
 
```
cfpb_mortgage_complaints/
├── data/                  # source CSV goes here (ignored by Git)
├── docs/
│   ├── findings.md        # full findings and recommendations
│   └── process_log.md     # dated record of decisions and results
├── results/               # exported query results (CSV)
├── scripts/
│   ├── 01_data_sampling.py
│   └── 03_load_data.py
├── sql/
│   ├── 02_create_tables.sql
│   ├── 03b_create_indexes.sql
│   ├── 04_validate_load.sql
│   ├── 05_data_cleaning.sql
│   └── 06_analysis.sql
├── pyproject.toml
├── uv.lock
└── README.md
```
 
Files are numbered in the order they run. Every SQL file records the result of each query in comments, and every cleaning rule points back to the validation check that supports it.
 
---
 
## How to reproduce
 
**Requirements:** PostgreSQL, Python 3.13+, [uv](https://docs.astral.sh/uv/)
 
1. **Clone the repository and install dependencies**
   ```bash
   git clone https://github.com/TheDanalyst13/cfpb_mortgage_complaints.git
   cd cfpb_mortgage_complaints
   uv sync
   ```
2. **Download the data** from the CFPB link above and save it as `data/complaints.csv`.
3. **Create the database and connection file**
   ```bash
   sudo -u postgres psql -c "CREATE DATABASE cfpb;"
   ```
   Create `.env` in the project root (it is ignored by Git):
   ```
   DB_URL=postgresql+psycopg2://postgres:YOUR_PASSWORD@localhost:5432/cfpb
   ```
4. **Build the table, load the data and add indexes**
   ```bash
   psql -h localhost -U postgres -d cfpb -f sql/02_create_tables.sql
   uv run scripts/03_load_data.py          # about 45-50 minutes for 18 million rows
   psql -h localhost -U postgres -d cfpb -f sql/03b_create_indexes.sql
   ```
5. **Build the clean view, then run validation and analysis**
   ```bash
   psql -h localhost -U postgres -d cfpb -f sql/05_data_cleaning.sql
   psql -h localhost -U postgres -d cfpb -f sql/04_validate_load.sql
   psql -h localhost -U postgres -d cfpb -f sql/06_analysis.sql
   ```
   `05` runs before `04` here because the last section of `04` uses the clean view.
 
---
 
## Methodology
 
**Load.** The table structure is defined in SQL (`02`) so column types are chosen deliberately: complaint ID as the primary key, ZIP code as text to keep leading zeros, and real date columns. Python reads the CSV in 100,000-row chunks and appends to that table. The load was verified by row count: 18,216,229 rows in the source = 18,216,229 in the database, with no duplicate complaint IDs.
 
**Cleaning.** The raw table is never modified. All cleaning happens in a view (`complaints_clean`), so the raw data always matches the source and any rule can be changed without reloading.
- **Products:** the CFPB relabeled products in April 2017 and August 2023. 21 product labels were combined into 9 consistent product groups, verified by matching each group to the sum of its source labels.
- **Outcomes:** retired response labels (2011–2012 and before April 2017) were mapped to current categories: Relief, No relief, Untimely, In progress and Unknown.
- **Dates:** 7,050 complaints from 2011–2014 show the company receiving them one day before the CFPB did. This consistent early-period offset was treated as same-day.
- **Mortgage issues:** mortgage issues were relabeled in April 2017 and regrouped into 6 issue groups and 4 lifecycle stages (servicing, origination, credit reporting, other). The old-to-new mapping is approximate, so April 2017 is treated as a break in trend charts.
 
**Metrics.**
- **Relief rate** = Relief ÷ (Relief + No relief), counting resolved complaints only
- **Late-response rate** = complaints marked not timely ÷ all complaints
- **Non-response rate** = complaints with no company response ÷ all complaints
 
**Time windows.**
- Volume questions use all years.
- Trends and outcome metrics use 2012–2025: 2011 and 2026 are partial years, and many 2026 complaints are still open.
- Sub-issue analysis uses August 2023 onward, when the CFPB began recording mortgage sub-issues.
 
Every decision and the evidence behind it is recorded in [docs/process_log.md](docs/process_log.md).
 
---
 
## Limitations
 
- **Complaint counts don't measure servicer quality.** Larger servicers handle more loans, and the dataset has no portfolio sizes. Comparisons use rates and shares, not raw counts.
- **Complaints are self-reported.** They reflect borrowers who chose to complain, not every borrower's experience.
- **Category changes.** Product, issue and response labels changed in 2012, April 2017 and August 2023. Groupings restore consistency, but some old-to-new mappings are approximate.
- **No resolution date.** The data shows when the CFPB sent a complaint to the company, but not when the company resolved it, so resolution time can't be measured.
- **No explanation text.** The data includes the outcome category (for example, "closed with explanation") but not the company's explanation or the consumer's own description.
- **Partial years.** 2011 has one month of data and 2026 about nine, and 2026 outcomes are incomplete.
- **Short sub-issue history.** Mortgage sub-issues exist only from August 2023, so sub-issue findings cover about three years.
 
---
 
## Next steps/roadmap
 
- [ ] **Servicer comparison (Analysis 6):** map renamed companies, then compare relief, late-response and non-response rates for the largest mortgage servicers in 2023–2025 to see whether the rise in non-response is industry-wide or concentrated
- [ ] **Geography (Analysis 7):** mortgage complaints by state, per capita
- [x] **Tableau Public dashboard:** issue mix over time, outcomes vs. peer products, and the post-2023 divergence
- [ ] **Faster load:** replace the pandas insert with PostgreSQL `COPY`
- [ ] **Data refresh:** rerun the pipeline on a newer download to see whether the 2023–2025 trends continue
 
---
 
## Author
 
TheDanalyst13
 
