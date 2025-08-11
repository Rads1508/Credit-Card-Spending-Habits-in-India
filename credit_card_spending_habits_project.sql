SELECT * FROM credit_card_transactions;

SELECT DISTINCT city FROM credit_card_transactions; -- 986
SELECT MIN(transaction_date), MAX(transaction_date) FROM credit_card_transactions; -- min:2013-10, max:2015-05
SELECT DISTINCT card_type FROM credit_card_transactions; -- 4, gold, plat, silver, signature
SELECT DISTINCT exp_type FROM credit_card_transactions; -- 6, bills,food,entertainment,grocery,fuel,travel

-- 1. Write a query to print top 5 cities with highest spends and their percentage contribution of total
-- credit card spends.
WITH cte1 as (
SELECT city, SUM(amount) as total_spend
FROM credit_card_transactions
GROUP BY city)
SELECT city, total_spend, total_spend*100/(SELECT SUM(amount) FROM credit_card_transactions) AS contribution_pct
FROM cte1
GROUP BY city
ORDER BY total_spend DESC
LIMIT 5;

-- 2. Write a query to print highest spend month and amount spent in that month for each card type.
WITH cte1 as (
SELECT YEAR(transaction_date) AS yr, MONTH(transaction_date) AS mnth, card_type, SUM(amount) AS amount_spent
FROM credit_card_transactions
GROUP BY yr, mnth, card_type)
SELECT yr, mnth, card_type, amount_spent
FROM (SELECT *, ROW_NUMBER() OVER(PARTITION BY card_type ORDER BY amount_spent DESC) AS rn
FROM cte1) A
WHERE rn= 1;
-- OR --
WITH cte1 AS (
SELECT YEAR(transaction_date) AS yr, MONTH(transaction_date) AS mnth, card_type, SUM(amount) AS amount_spent
FROM credit_card_transactions
GROUP BY yr, mnth, card_type),
cte2 AS (SELECT *, ROW_NUMBER() OVER(PARTITION BY card_type ORDER BY amount_spent DESC) AS rn
FROM cte1)
SELECT yr, mnth, card_type, amount_spent
FROM cte2 WHERE rn= 1;

-- 3- write a query to print the transaction details(all columns from the table) for each card type when
-- it reaches a cumulative of 1000000 total spends(We should have 4 rows in the o/p one for each card type)
WITH cte1 AS (
SELECT *, SUM(amount) OVER(PARTITION BY card_type ORDER BY transaction_date, transaction_id) AS cumulative_spend
FROM credit_card_transactions),
cte2 AS (
SELECT *, ROW_NUMBER() OVER(PARTITION BY card_type ORDER BY cumulative_spend) AS rn
FROM cte1
WHERE cumulative_spend>=1000000)
SELECT * FROM cte2 WHERE rn=1;

-- 4. Write a query to find city which had lowest percentage spend for gold card type
WITH cte1 AS (
SELECT city, sum(amount) AS gold_spend
FROM credit_card_transactions
WHERE card_type= 'Gold'
GROUP BY city),
cte2 AS (
SELECT city, SUM(amount) AS total_spend
FROM credit_card_transactions
GROUP BY city)
SELECT cte1.city, gold_spend*100/total_spend AS spend_pct
FROM cte1 JOIN cte2 ON cte1.city=cte2.city
ORDER BY spend_pct
LIMIT 1;

-- 5. Write a query to print 3 columns: city,highest_expense_type,lowest_expense_type
-- (example format : Delhi , bills, Fuel)
WITH cte1 AS (
SELECT city, exp_type, sum(amount) as total_amount
FROM credit_card_transactions
GROUP BY exp_type, city),
cte2 AS(
SELECT *, ROW_NUMBER() OVER(PARTITION BY city ORDER BY total_amount DESC) AS rn_desc,
		ROW_NUMBER() OVER(PARTITION BY city ORDER BY total_amount ASC) AS rn_asc
FROM cte1)
SELECT city, max(CASE WHEN rn_asc=1 then exp_type END) as lowest_exp_type,
		max(CASE WHEN rn_desc=1 then exp_type END) as highest_exp_type
FROM cte2
GROUP BY city;

-- 6. Write a query to find percentage contribution of spends by females for each expense type
WITH cte1 AS(
SELECT exp_type, SUM(amount) as female_spends
FROM credit_card_transactions
WHERE gender= 'F'
GROUP BY exp_type),
cte2 AS (SELECT exp_type, SUM(amount) as total_spends
FROM credit_card_transactions
GROUP BY exp_type)
SELECT cte1.exp_type, (female_spends*100/total_spends) as female_contribution_pct
FROM cte1 JOIN cte2 on cte1.exp_type= cte2.exp_type
ORDER BY female_contribution_pct DESC;
-- OR --
SELECT exp_type, SUM(CASE WHEN gender= 'F' THEN amount ELSE 0 END)*100/SUM(amount) AS female_contribution_pct
FROM credit_card_transactions
GROUP BY exp_type
ORDER BY female_contribution_pct DESC;

-- 7. Which card and expense type combination saw highest month over month growth in Jan-2014
WITH cte1 AS(
SELECT YEAR(transaction_date) as yr, MONTH(transaction_date) as mnth, card_type, exp_type, 
		SUM(amount) AS total_amount
FROM credit_card_transactions
GROUP BY yr, mnth, card_type, exp_type)
SELECT *, (total_amount-prev_spend)*100/prev_spend AS mom_growth
FROM (
SELECT *, LAG(total_amount) OVER(PARTITION BY card_type, exp_type ORDER BY yr, mnth) AS prev_spend
FROM cte1) A
WHERE yr= 2014 AND mnth= 1
ORDER BY mom_growth DESC
LIMIT 1;

-- 8. During weekends which city has the highest total spend to total no of transcations ratio
SELECT city, SUM(amount)*100/COUNT(1) AS ratio
FROM credit_card_transactions
WHERE DAYOFWEEK(transaction_date) IN (1,7)
GROUP BY city
ORDER BY ratio DESC
LIMIT 1;

-- 9. Which city took least number of days to reach its 500th transaction after the first transaction in that city
WITH cte1 AS (
SELECT city, transaction_date, ROW_NUMBER() OVER(PARTITION BY city ORDER BY transaction_date) as rn
FROM credit_card_transactions)
SELECT city, DATEDIFF(max(transaction_date), min(transaction_date)) AS no_of_days
FROM cte1 WHERE rn= 1 OR rn= 500
GROUP BY city
HAVING COUNT(1)= 2
ORDER BY no_of_days
LIMIT 1;
