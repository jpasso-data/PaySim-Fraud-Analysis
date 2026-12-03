-- PaySim Fraud Analysis: BigQuery queries
-- Dataset: paysim-fraud-jpasso.paysim.transactions (6,362,620 rows)

-- 1a. Confusion matrix: built-in flag vs actual fraud
SELECT isFlaggedFraud, isFraud, COUNT(*) AS transactions
FROM `paysim-fraud-jpasso.paysim.transactions`
GROUP BY isFlaggedFraud, isFraud
ORDER BY isFlaggedFraud DESC, isFraud DESC;

-- 1b. Fraud by type, and what the flag covered
SELECT type,
  SUM(isFraud) AS fraud,
  SUM(isFlaggedFraud) AS flagged
FROM `paysim-fraud-jpasso.paysim.transactions`
GROUP BY type
ORDER BY fraud DESC;

-- 1c. Did the flag follow its own $200K rule?
SELECT isFlaggedFraud,
  COUNT(*) AS fraud_transfers,
  SUM(CASE WHEN amount > 200000 THEN 1 ELSE 0 END) AS over_200k,
  SUM(CASE WHEN newbalanceOrig = oldbalanceOrg THEN 1 ELSE 0 END) AS balance_unchanged
FROM `paysim-fraud-jpasso.paysim.transactions`
WHERE type = 'TRANSFER'
  AND isFraud = 1
GROUP BY isFlaggedFraud;

-- 1d. The split transfers
SELECT transaction_id, step, nameOrig, amount, oldbalanceOrg
FROM `paysim-fraud-jpasso.paysim.transactions`
WHERE isFlaggedFraud = 1
ORDER BY step, oldbalanceOrg;

-- 2a. The scorecard for one rule. The Overnight Rule. 
SELECT
  COUNT(*) AS reviews_needed,
  SUM(isFraud) AS frauds_caught,
  COUNT(*) - SUM(isFraud) AS false_alarms,
  ROUND(100 * SUM(isFraud) /
    (SELECT SUM(isFraud) FROM `paysim-fraud-jpasso.paysim.transactions`), 1) AS pct_frauds_caught,
  ROUND(100 * SUM(CASE WHEN isFraud = 1 THEN amount ELSE 0 END) /
    (SELECT SUM(amount) FROM `paysim-fraud-jpasso.paysim.transactions` WHERE isFraud = 1), 1) AS pct_fraud_dollars_caught,
  ROUND((COUNT(*) - SUM(isFraud)) / SUM(isFraud), 1) AS false_alarms_per_catch
FROM `paysim-fraud-jpasso.paysim.transactions`
WHERE type IN ('TRANSFER', 'CASH_OUT')
  AND hour_of_day BETWEEN 0 AND 5;

-- 2b. Built-in flag
SELECT
  COUNT(*) AS reviews_needed,
  SUM(isFraud) AS frauds_caught,
  COUNT(*) - SUM(isFraud) AS false_alarms,
  ROUND(100 * SUM(isFraud) /
    (SELECT SUM(isFraud) FROM `paysim-fraud-jpasso.paysim.transactions`), 1) AS pct_frauds_caught,
  ROUND(100 * SUM(CASE WHEN isFraud = 1 THEN amount ELSE 0 END) /
    (SELECT SUM(amount) FROM `paysim-fraud-jpasso.paysim.transactions` WHERE isFraud = 1), 1) AS pct_fraud_dollars_caught,
  ROUND((COUNT(*) - SUM(isFraud)) / SUM(isFraud), 1) AS false_alarms_per_catch
FROM `paysim-fraud-jpasso.paysim.transactions`
WHERE isFlaggedFraud = 1;

-- 2c. Stated rule
SELECT
  COUNT(*) AS reviews_needed,
  SUM(isFraud) AS frauds_caught,
  COUNT(*) - SUM(isFraud) AS false_alarms,
  ROUND(100 * SUM(isFraud) /
    (SELECT SUM(isFraud) FROM `paysim-fraud-jpasso.paysim.transactions`), 1) AS pct_frauds_caught,
  ROUND(100 * SUM(CASE WHEN isFraud = 1 THEN amount ELSE 0 END) /
    (SELECT SUM(amount) FROM `paysim-fraud-jpasso.paysim.transactions` WHERE isFraud = 1), 1) AS pct_fraud_dollars_caught,
  ROUND((COUNT(*) - SUM(isFraud)) / SUM(isFraud), 1) AS false_alarms_per_catch
FROM `paysim-fraud-jpasso.paysim.transactions`
WHERE type = 'TRANSFER' AND amount > 200000;

-- 2d. Both steps over $200k
SELECT
  COUNT(*) AS reviews_needed,
  SUM(isFraud) AS frauds_caught,
  COUNT(*) - SUM(isFraud) AS false_alarms,
  ROUND(100 * SUM(isFraud) /
    (SELECT SUM(isFraud) FROM `paysim-fraud-jpasso.paysim.transactions`), 1) AS pct_frauds_caught,
  ROUND(100 * SUM(CASE WHEN isFraud = 1 THEN amount ELSE 0 END) /
    (SELECT SUM(amount) FROM `paysim-fraud-jpasso.paysim.transactions` WHERE isFraud = 1), 1) AS pct_fraud_dollars_caught,
  ROUND((COUNT(*) - SUM(isFraud)) / SUM(isFraud), 1) AS false_alarms_per_catch
FROM `paysim-fraud-jpasso.paysim.transactions`
WHERE type IN ('TRANSFER', 'CASH_OUT') AND amount > 200000;

-- 2e. Both steps over $1 million
SELECT
  COUNT(*) AS reviews_needed,
  SUM(isFraud) AS frauds_caught,
  COUNT(*) - SUM(isFraud) AS false_alarms,
  ROUND(100 * SUM(isFraud) /
    (SELECT SUM(isFraud) FROM `paysim-fraud-jpasso.paysim.transactions`), 1) AS pct_frauds_caught,
  ROUND(100 * SUM(CASE WHEN isFraud = 1 THEN amount ELSE 0 END) /
    (SELECT SUM(amount) FROM `paysim-fraud-jpasso.paysim.transactions` WHERE isFraud = 1), 1) AS pct_fraud_dollars_caught,
  ROUND((COUNT(*) - SUM(isFraud)) / SUM(isFraud), 1) AS false_alarms_per_catch
FROM `paysim-fraud-jpasso.paysim.transactions`
WHERE type IN ('TRANSFER', 'CASH_OUT') AND amount > 1000000;

-- 2f. Overnight and over $200k
SELECT
  COUNT(*) AS reviews_needed,
  SUM(isFraud) AS frauds_caught,
  COUNT(*) - SUM(isFraud) AS false_alarms,
  ROUND(100 * SUM(isFraud) /
    (SELECT SUM(isFraud) FROM `paysim-fraud-jpasso.paysim.transactions`), 1) AS pct_frauds_caught,
  ROUND(100 * SUM(CASE WHEN isFraud = 1 THEN amount ELSE 0 END) /
    (SELECT SUM(amount) FROM `paysim-fraud-jpasso.paysim.transactions` WHERE isFraud = 1), 1) AS pct_fraud_dollars_caught,
  ROUND((COUNT(*) - SUM(isFraud)) / SUM(isFraud), 1) AS false_alarms_per_catch
FROM `paysim-fraud-jpasso.paysim.transactions`
WHERE type IN ('TRANSFER', 'CASH_OUT')
  AND hour_of_day BETWEEN 0 AND 5
  AND amount > 200000;

-- 2g. Every transfer
SELECT
  COUNT(*) AS reviews_needed,
  SUM(isFraud) AS frauds_caught,
  COUNT(*) - SUM(isFraud) AS false_alarms,
  ROUND(100 * SUM(isFraud) /
    (SELECT SUM(isFraud) FROM `paysim-fraud-jpasso.paysim.transactions`), 1) AS pct_frauds_caught,
  ROUND(100 * SUM(CASE WHEN isFraud = 1 THEN amount ELSE 0 END) /
    (SELECT SUM(amount) FROM `paysim-fraud-jpasso.paysim.transactions` WHERE isFraud = 1), 1) AS pct_fraud_dollars_caught,
  ROUND((COUNT(*) - SUM(isFraud)) / SUM(isFraud), 1) AS false_alarms_per_catch
FROM `paysim-fraud-jpasso.paysim.transactions`
WHERE type = 'TRANSFER'; 

-- 3a. Fraud vs normal amounts (median, average, quartiles)
SELECT DISTINCT
  type,
  isFraud,
  COUNT(*) OVER (PARTITION BY type, isFraud) AS transactions,
  ROUND(AVG(amount) OVER (PARTITION BY type, isFraud), 2) AS avg_amount,
  ROUND(PERCENTILE_CONT(amount, 0.25) OVER (PARTITION BY type, isFraud), 2) AS q1,
  ROUND(PERCENTILE_CONT(amount, 0.5)  OVER (PARTITION BY type, isFraud), 2) AS median,
  ROUND(PERCENTILE_CONT(amount, 0.75) OVER (PARTITION BY type, isFraud), 2) AS q3
FROM `paysim-fraud-jpasso.paysim.transactions`
WHERE type IN ('TRANSFER', 'CASH_OUT')
ORDER BY type, isFraud;

-- 3b. Fraud rate by amount range
SELECT
  CASE
    WHEN amount < 10000    THEN '1. Under $10K'
    WHEN amount < 100000   THEN '2. $10K to $100K'
    WHEN amount < 200000   THEN '3. $100K to $200K'
    WHEN amount < 1000000  THEN '4. $200K to $1M'
    WHEN amount < 10000000 THEN '5. $1M to $10M'
    ELSE '6. $10M and up'
  END AS amount_range,
  COUNT(*) AS transactions,
  SUM(isFraud) AS frauds,
  ROUND(100 * SUM(isFraud) / COUNT(*), 2) AS pct_fraud
FROM `paysim-fraud-jpasso.paysim.transactions`
WHERE type IN ('TRANSFER', 'CASH_OUT')
GROUP BY amount_range
ORDER BY amount_range;

-- 3c. Frauds at exactly $10 million
SELECT type, COUNT(*) AS frauds_at_10m
FROM `paysim-fraud-jpasso.paysim.transactions`
WHERE isFraud = 1
  AND amount = 10000000
GROUP BY type;

-- 4a. Fraud by hour of day
SELECT
  hour_of_day,
  COUNT(*) AS transactions,
  SUM(isFraud) AS frauds,
  ROUND(100 * SUM(isFraud) / COUNT(*), 2) AS pct_fraud
FROM `paysim-fraud-jpasso.paysim.transactions`
GROUP BY hour_of_day
ORDER BY hour_of_day;

-- 4b. Time blocks
SELECT
  CASE
    WHEN hour_of_day BETWEEN 0 AND 5   THEN '1. Overnight (12 to 6 AM)'
    WHEN hour_of_day BETWEEN 6 AND 11  THEN '2. Morning (6 AM to 12 PM)'
    WHEN hour_of_day BETWEEN 12 AND 17 THEN '3. Afternoon (12 to 6 PM)'
    ELSE '4. Evening (6 PM to 12 AM)'
  END AS time_block,
  COUNT(*) AS transactions,
  SUM(isFraud) AS frauds,
  ROUND(100 * SUM(isFraud) / COUNT(*), 2) AS pct_fraud,
  ROUND(100 * SUM(isFraud) /
    (SELECT SUM(isFraud) FROM `paysim-fraud-jpasso.paysim.transactions`), 1) AS share_of_all_fraud
FROM `paysim-fraud-jpasso.paysim.transactions`
GROUP BY time_block
ORDER BY time_block;

-- 4c. Fraud by day
SELECT
  day,
  COUNT(*) AS transactions,
  SUM(isFraud) AS frauds,
  ROUND(100 * SUM(isFraud) / COUNT(*), 2) AS pct_fraud
FROM `paysim-fraud-jpasso.paysim.transactions`
GROUP BY day
ORDER BY day;


