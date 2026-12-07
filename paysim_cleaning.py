"""
PaySim cleaning script
Joe Passo | jpasso-data | PaySim-Fraud-Analysis

Rebuilds the cleaned PaySim table from the raw Kaggle file, then checks it.
Written with AI assistance (Claude). All cleaning decisions are my own.

Input:  PS_20174392719_1491204439457_log.csv (raw Kaggle file, about 494 MB)
Output: paysim_clean.csv        all 6,362,620 rows, for BigQuery
        paysim_sample_100k.csv  100,000 random rows, for Excel exploration
        paysim_all_fraud.csv    all 8,213 fraud rows, for Excel cross-checks

How to run: put this file and the raw CSV in the same folder, then run
    python paysim_cleaning.py
It needs the duckdb package (pip install duckdb). DuckDB runs SQL on a CSV
file directly, so the cleaning logic below is written in SQL.
"""

import duckdb

RAW_FILE = "PS_20174392719_1491204439457_log.csv"

# ---------------------------------------------------------------------------
# Block 1: Connect to DuckDB
# Joe: This opens a temporary database so I can run SQL on the raw CSV file. Nothing is saved until the export in Block 4.
# ---------------------------------------------------------------------------
con = duckdb.connect()


# ---------------------------------------------------------------------------
# Block 2: Build the cleaned table
# Joe: This reads the raw file and adds four new columns while keeping all the originals, including the balance columns.
#   transaction_id   = row number in the raw file, so any row can be traced back
#   day              = day of the month: steps 1-24 are day 1, 25-48 day 2, ...
#   hour_of_day      = hour on a 24-hour clock, 0 to 23
#   zero_amount_flag = 1 for the $0 transactions (kept and flagged, not deleted)
# ---------------------------------------------------------------------------
con.execute(f"""
    CREATE TABLE clean AS
    SELECT
        ROW_NUMBER() OVER () AS transaction_id,
        step,
        ((step - 1) // 24) + 1 AS day,
        (step - 1) % 24 AS hour_of_day,
        type, amount,
        nameOrig, oldbalanceOrg, newbalanceOrig,
        nameDest, oldbalanceDest, newbalanceDest,
        isFraud, isFlaggedFraud,
        CASE WHEN amount = 0 THEN 1 ELSE 0 END AS zero_amount_flag
    FROM read_csv_auto('{RAW_FILE}')
""")


# ---------------------------------------------------------------------------
# Block 3: Check the cleaned table
# Joe: Counts the cleaned table and compares each count to the numbers I already confirmed in BigQuery and Excel, printing PASS or FAIL for each.
# ---------------------------------------------------------------------------
def check(label, sql, expected):
    actual = con.execute(sql).fetchone()[0]
    result = "PASS" if actual == expected else "FAIL"
    print(f"{result}  {label}: {actual:,} (expected {expected:,})")
    return actual == expected

all_passed = all([
    check("Total rows", "SELECT COUNT(*) FROM clean", 6_362_620),
    check("Fraud rows", "SELECT SUM(isFraud) FROM clean", 8_213),
    check("Flagged rows", "SELECT SUM(isFlaggedFraud) FROM clean", 16),
    check("$0 rows kept", "SELECT SUM(zero_amount_flag) FROM clean", 16),
    check("$0 rows that are fraud cash-outs",
          "SELECT COUNT(*) FROM clean WHERE zero_amount_flag = 1 "
          "AND isFraud = 1 AND type = 'CASH_OUT'", 16),
    check("Lowest day", "SELECT MIN(day) FROM clean", 1),
    check("Highest day", "SELECT MAX(day) FROM clean", 31),
    check("Lowest hour", "SELECT MIN(hour_of_day) FROM clean", 0),
    check("Highest hour", "SELECT MAX(hour_of_day) FROM clean", 23),
    check("Overnight frauds (hours 0-5)",
          "SELECT SUM(isFraud) FROM clean WHERE hour_of_day < 6", 2_054),
])


# ---------------------------------------------------------------------------
# Block 4: Export the three files
# Joe: If every check passed, this writes the three files: the full cleaned data, a 100,000-row sample, and all fraud rows. The sample uses a fixed seed (42), so it picks the same rows every run.
# ---------------------------------------------------------------------------
if all_passed:
    con.execute("""COPY (SELECT * FROM clean ORDER BY transaction_id)
                   TO 'paysim_clean.csv' (HEADER)""")
    con.execute("""COPY (SELECT * FROM clean USING SAMPLE reservoir(100000 ROWS)
                         REPEATABLE (42) ORDER BY transaction_id)
                   TO 'paysim_sample_100k.csv' (HEADER)""")
    con.execute("""COPY (SELECT * FROM clean WHERE isFraud = 1
                         ORDER BY transaction_id)
                   TO 'paysim_all_fraud.csv' (HEADER)""")
    print("\nAll checks passed. Wrote paysim_clean.csv, "
          "paysim_sample_100k.csv and paysim_all_fraud.csv.")
else:
    print("\nAt least one check failed, so no files were written.")
