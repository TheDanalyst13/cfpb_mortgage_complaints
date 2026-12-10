# Results and actions

This analysis covers 18,216,229 consumer complaints submitted to the Consumer Financial Protection Bureau (CFPB) between December 2011 and October 2026, including 462,258 about mortgages. Mortgage's share of all complaints fell from 52.7% in 2012 to 0.5% in 2025, but that drop reflects the rapid growth of credit reporting complaints, not fewer mortgage complaints: mortgage volume has held steady around 21,000–27,000 a year since 2018. For that reason, the findings below compare rates and shares within mortgage rather than raw counts.

Trend and outcome results use full years (2012–2025), since 2011 and 2026 are partial and 2026 outcomes are still incomplete. Each finding closes with a recommendation from a mortgage servicing operations perspective.

See the README for data limitations.

## Finding 1: Mortgage complaints are a servicing problem, not an origination problem

**Evidence:** Servicing is 79.5% of mortgage complaints (payment process 41.4%, struggling to pay 38.1%); origination is 17.3%.

**Why it matters:** Four out of five mortgage complaints arise after the loan closes. Origination is a one-time event; servicing is ongoing and can last up to 30 years, so that is where the complaints pile up. Reducing complaints is mostly a servicing operations responsibility, not an origination or sales one.  

**Recommendation:** For payment process, the largest sub-issue is escrow, taxes, or insurance (31.9%). Within Regulation X timing requirements, send escrow analysis disclosures earlier so borrowers have more time to understand the upcoming changes before they take effect. When the payment will rise by more than $100 per month, have a specialist make contact with the borrower prior to changes taking effect to answer questions. Review escrow-related complaints within 60 days of each analysis cycle to measure whether the changes reduce them.

Communication in hardship cases will be addressed in Finding 2.

*Source: Analysis 4 (`results/04_mortgage_issues.csv`), Analysis 4b (`results/04b_mortgage_issue_subissue.csv`) - sub-issues recorded Aug 2023-2026*

## Finding 2: Communication breakdowns drive complaints, especially for borrowers in hardship

**Evidence:** Communication is the top sub-issue in 3 of 4 servicing and origination issue groups. More borrowers facing hardship complain about this (8,510) than about foreclosure itself (4,324).


**Why it matters:** Communication is entirely within a servicer's control. Hardship outcomes are often limited by investor guidelines or program rules, but responding to contact attempts, providing updates and avoiding handoffs are not. Delays have real stress and financial impacts on the borrowers, which helps explain why these concentrate in hardship cases (42.3% in struggling-to-pay complaints versus about 25% in the other mortgage groups). 

**Recommendation:** Go beyond Regulation X requirements of continuity of contact: when a borrower is facing hardship, narrow this to no more than 3 specialists making contact with the borrower to avoid handoffs, with one person being the primary. If no updates are available, have the lead reach out to the borrower every 3 business days while the review is pending just to give the borrower that status update. Track the percentage of pending reviews updated within three business days and the number of staff contacts per case, with the goal of reducing communication complaints below the current 42.3% of hardship complaints.

*Source: Analysis 4b (`results/04b_mortgage_issue_subissue.csv`) - sub-issues recorded Aug 2023-2026*

## Finding 3: Payment-process complaints are a steady baseline that market cycles don't change

**Evidence:** Payment-process complaints held at about 11,000–13,000 a year from 2014 to 2025. Struggling-to-pay complaints fell from 29,138 (2013) to 5,204 (2020), and origination complaints peaked during the 2020–2021 refinance wave.

**Why it matters:** Payment-process complaints don't rise and fall with the market. Hardship and origination complaints, by contrast, surged and receded with the foreclosure-crisis aftermath, 2020 forbearance, and the refinance wave. That makes payment-process problems, led by escrow, a permanent part of servicing work rather than a temporary spike: they won't go away on their own when conditions change, so they need a standing fix, while cyclical issues need a plan to scale capacity up and down.

**Recommendation:** Carry enough staff to handle the payment-process work with a planned capacity buffer. This allows the associates to cross-train in handling hardship and loss mitigation work for their cyclical swells while not being overstaffed during the downswings. Watch delinquency rates and interest-rate moves as early warning signs, and shift cross-trained staff to hardship work before complaint volume rises. Additionally, this buffer would provide time to accommodate the escrow outreach recommended in Finding 1. Track the share of hardship work absorbed by the cross-trained staff during a surge without new hires. 

*Source: Analysis 4c (`results/04c_mortgage_issues_by_year.csv`)*

## Finding 4: Mortgage complaints rarely end in relief, and the issue mix doesn't explain it

**Evidence:** Mortgage complaints end in relief 7.9% of the time vs. 32.8% for credit cards and 22.2% for checking. Even the highest-relief mortgage issue (11.0%) is far below peers.

**Why it matters:** A low relief rate doesn't by itself mean poor servicing. Many mortgage complaints involve decisions bound by investor guidelines, escrow rules, or loan terms, where "closed with explanation" can be the correct outcome. But the gap holds across every mortgage issue, including payment-process errors that servicers can correct, so the issue mix alone doesn't explain it. When most complaints end with an explanation rather than a fix, the question becomes why that explanation didn't reach the borrower before they filed a complaint — which points back to the communication gaps in Finding 2. 

**Recommendation:** Servicers should review their "closed with explanation" cases to identify which explanations borrowers most often didn't receive before filing. Add those explanations to proactive communications (escrow analysis letters, hardship status updates, and first-contact scripts). Check how often the same explanations surface in later complaints. If it's working, repeat topics should decline.

*Source: Analysis 5 (`results/05_outcomes_by_product.csv`), Analysis 5b (`results/05b_mortgage_outcomes_by_issue.csv`)*

## Finding 5: Since 2023, mortgage complaint handling has diverged from other banking products

**Evidence:** Mortgage relief fell to about 4.5–4.9% in 2023-2025, while credit card relief rose (31% in 2022 to 38.4% in 2024). Non-response went from 0.11% to 0.29% to 0.60% (2023–2025), 6–7 times the peer rate by 2025.

**Why it matters:** A complaint with no response is the clearest servicing failure in the data: the borrower gets neither a fix nor an explanation. Credit card and checking non-response stayed far lower (0.03-0.10%) and credit card relief rose over the same period, the decline is specific to mortgage rather than a change in how the CFPB handles complaints. The timing coincides with heavy consolidation and servicing transfers in the industry, which can strain complaint-handling capacity, though this data can't confirm the cause. Whether the rise is spread across the industry or concentrated in a few servicers is the next question (see [Next steps/roadmap](../README.md#next-stepsroadmap) in the README).

**Recommendation:** Track complaint non-response rate monthly against a peer benchmark. Flag any responses approaching the 15-day response window. Treat servicing transfers as a known risk point with added complaint-handling capacity during and after a transfer. Monitor non-response rate and keep it at or below the 2023 level (0.11%).

*Source: Analysis 5c (`results/05c_mortgage_outcomes_by_year.csv`), Analysis 5d (`results/05d_outcomes_by_year_peers.csv`)*