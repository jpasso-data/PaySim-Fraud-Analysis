# PaySim Fraud Audit: Built-in Flag vs. Better Rules

**How well did a mobile-money company's built-in fraud flag work, and could a simple rule do better?**

**[View the interactive Tableau dashboard](https://public.tableau.com/app/profile/joseph.passo/viz/PaySimFraudAuditBuilt-inFlagvs_BetterRules/PaySimFraudAudit)**

![PaySim Fraud Audit dashboard](dashboard.png)

---

## Summary

The built-in fraud flag caught **16 of 8,213 frauds (0.2%)**. It never raised a false alarm, but it missed 8,197 real frauds, including 2,724 transfers that broke its own stated $200K rule.

Using only transaction type, amount and time, I tested seven alternative rules. **Reviewing transfers and cash-outs between midnight and 6 AM** catches **2,054 frauds, 128 times more than the built-in flag**, with about **4 false alarms per catch**. That is roughly 350 reviews a day for an investigations team.

## The data

- **Source:** [Synthetic Financial Datasets for Fraud Detection (PaySim)](https://www.kaggle.com/datasets/ealaxi/paysim1) on Kaggle
- **Size:** 6,362,620 simulated mobile-money transactions over 743 hours (about 30 days), built from real transaction logs
- **Key columns:** transaction type, amount, sender and receiver balances, `isFraud` (the truth) and `isFlaggedFraud` (the system's built-in flag)

## Tools

| Step | Tool |
| --- | --- |
| Cleaning | Python (AI-assisted; all cleaning decisions my own) |
| Exploration | Excel (100,000-row random sample plus an all-fraud file) |
| Analysis | SQL in Google BigQuery (17 queries, see [paysim_queries.sql](paysim_queries.sql)) |
| Visualization | Tableau Public |

The full dataset exceeds Excel's 1,048,576-row limit, so cleaning was done with Python and the analysis with SQL. Excel was used on a 100,000-row random sample for exploration, and on a file of all 8,213 frauds to cross-check fraud counts against BigQuery.

## Cleaning decisions

1. **No blanks or duplicate rows** were found.
2. **Balance columns kept but excluded from the analysis.** On about 90% of normal transfers and cash-outs, the old balance minus the amount does not equal the new balance. No fraud rule uses these columns. The one exception is descriptive: in Finding 1, all 16 flagged transfers left the sender's balance unchanged. That is reported as a clue to how the flag works, not used as a rule.
3. **16 fraud cash-outs with a $0 amount** were kept and marked with a new `zero_amount_flag` column. They are real fraud records, so removing them would undercount fraud.
4. **Added `day` and `hour_of_day`** columns from the `step` column to study when fraud happens.
5. **Added `transaction_id`** (row number in the original file) so any row can be traced back to the raw data.
6. **Verified** that the cleaned file still has all 6,362,620 rows and all 8,213 frauds.

The cleaning is saved as [paysim_cleaning.py](paysim_cleaning.py), so anyone can rebuild the cleaned table from the raw Kaggle file. It runs 10 checks (row count, fraud count, flagged rows, the 16 $0 fraud cash-outs, the day and hour ranges, and overnight frauds) and writes the output files only if every check passes. All 10 passed when I reran it on Dec 7, 2026.

## Findings

### 1. The built-in flag barely worked

| Flagged? | Real fraud? | Count | What happened |
| --- | --- | --- | --- |
| Yes | Yes | 16 | Caught |
| No | Yes | 8,197 | Missed |
| Yes | No | 0 | False alarm |
| No | No | 6,354,407 | Correctly left alone |

- Fraud follows a two-step scheme: **TRANSFER** stolen money to another account, then **CASH_OUT**. The flag only watched transfers, so 4,116 fraudulent cash-outs (half of all fraud) were never checked.
- The dataset says the flag targets transfers over $200,000. **2,740 fraudulent transfers were over $200K, but only 16 were flagged.**
- All 16 flagged transfers share one trait: the sender's balance never changed. The flag appears to mark blocked transfers, not to monitor activity.

### 2. A better rule: the trade-off

| Rule | Reviews needed | Frauds caught | % of frauds caught | % of fraud dollars caught | False alarms per catch |
| --- | --- | --- | --- | --- | --- |
| Built-in flag | 16 | 16 | 0.2% | 0.65% | 0 |
| Stated rule: TRANSFER over $200K | 409,110 | 2,740 | 33.4% | 49.4% | 148.3 |
| TRANSFER or CASH_OUT over $200K | 1,197,669 | 5,471 | 66.6% | 98.2% | 217.9 |
| TRANSFER or CASH_OUT over $1M | 130,507 | 2,706 | 33.0% | 86.8% | 47.2 |
| **Overnight (12 to 6 AM)** | **10,755** | **2,054** | **25.0%** | **24.8%** | **4.2** |
| Overnight + over $200K | 5,129 | 1,390 | 16.9% | 24.3% | 2.7 |
| Every TRANSFER | 532,909 | 4,097 | 49.9% | 50.3% | 129.1 |

- **Every rule is a trade-off:** catching more fraud means reviewing more innocent transactions.
- **The stated $200K rule would be unworkable:** 409,110 reviews, with 148 innocent customers checked for every fraud found.
- **The overnight rule is the most efficient:** about 1 in 5 flags is real fraud.
- **The over-$1M rule protects the most money per review:** it catches a third of the frauds but 87% of the dollars stolen ($10.46B of $12.06B).

### 3. Bigger transactions are riskier

Among transfers and cash-outs, **1 in 20 transactions over $10M is fraud (5.08%)**, compared with about 1 in 700 between $100K and $200K (0.14%). 287 frauds were exactly $10,000,000, which points to a per-transaction cap.

### 4. Fraud never sleeps

Each quarter of the day holds about 25% of all fraud, but normal activity nearly stops overnight. So **about 1 in 22 overnight transactions is fraud**, compared with about 1 in 1,400 in the afternoon. The worst hour is **4 AM, at 22.3%**.

## Recommendation

Add an overnight review queue for transfers and cash-outs between midnight and 6 AM, and extend monitoring to cash-outs, which the built-in flag never checked. For the highest-dollar protection, add a review for transfers and cash-outs over $1M. Validate both rules on real bank data before adopting them.

## Limitations

1. **The data is simulated.** Findings show how to audit a fraud control; real data is needed before changing an actual rule.
2. **The overnight finding partly reflects the simulator**, which generates fraud at a steady rate. Customers really do sleep at night, so the pattern is plausible, but it needs validation.
3. **Day-of-month patterns are a simulator artifact** (for example, day 31 has 272 transactions and all are fraud), so they are not presented as findings.
4. **Balance columns are unreliable**, so no rule uses them.
5. **Merchant balances aren't tracked**, so merchant-level analysis isn't possible.
6. **Three pairs of flagged transfers look like structuring** (a $10M transfer plus the exact remainder), but the sender IDs differ, so splitting is suggested, not proven.

## Files

| File | What it is |
| --- | --- |
| [paysim_cleaning.py](paysim_cleaning.py) | Python cleaning script (DuckDB): rebuilds the cleaned table and checks it |
| [paysim_queries.sql](paysim_queries.sql) | All 17 BigQuery queries used in the analysis |
| [dashboard.png](dashboard.png) | Image of the Tableau dashboard |
| `README.md` | This write-up |

The raw data (about 494 MB) is not included. Download it from [Kaggle](https://www.kaggle.com/datasets/ealaxi/paysim1). To rebuild the cleaned files, put the raw CSV next to `paysim_cleaning.py`, run `pip install duckdb`, then `python paysim_cleaning.py`.

## AI disclosure

Data cleaning and SQL queries were developed with AI assistance (Claude); all analytical decisions and findings are my own.

---

**Joseph Passo** · [GitHub: jpasso-data](https://github.com/jpasso-data) · [Tableau Public](https://public.tableau.com/app/profile/joseph.passo)
