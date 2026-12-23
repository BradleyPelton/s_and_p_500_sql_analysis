-- AUTHOR: Bradley Pelton
-- SUBJECT: Final Project - SQL Queries
-- DATE: 2026-12-23
-- COURSE: COMPSCIX409.1-032
-- SUMMARY: This document includes 6 queries for the analytical database created for my final project. 
--          I added both technical and economical/subject background to each query to help explain my reasoning.

--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
-- QUERY ONE: Total dividends/bond by each sector.
-- This is an interesting query because we are using a accumulation data to obtain a single snapshot of the data!
-- By simply grabbing the latest snapshot will have the sum of all dividends issued. This shows the power of accumulation data since
-- we could also do a difference of (TODAY - YESTERDAY) to obtain the number of dividends issued.
-- From a economic standpoint, it was interesting to see financial services pay out so many dividends. After investigation, the big banks
-- and insurance companies tend ot pay dividends consistently and of high value.

SELECT sd.sector_name, SUM(dft.total_dividends_issued_to_date) as sum_sector_dividends
FROM dividend_fact_table dft
INNER JOIN sector_dimension sd
ON sd.sector_id = dft.sector_id 
WHERE dft.date_id IN (
	SELECT date_id -- Select the most recent day in the date_dimension table
	FROM date_dimension
	ORDER BY year DESC, month DESC, day DESC
	LIMIT 1
)
GROUP BY sd.sector_name
ORDER BY sum_sector_dividends DESC;


--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
-- QUERY TWO: Company that issued the most dividends in 365 days
-- Sticking with the dividents fact table, we can use the logic described in the previous query to 
-- calculate how much dividends were issued by using (TOTAL_AT_TIME_2 - TOTAL_AT_TIME_1)
-- Inner joining the same table can be very expensive, so enforcing strict `ON` clauses helps optimize this query.
-- From an Economics perspetive, "Altria Group" issues a large dividend yearly since it is a cash-light business.

SELECT 
	cd.company_name
	, dft1.total_dividends_issued_to_date dividends_start
	, dft2.total_dividends_issued_to_date dividends_end
	, dft2.total_dividends_issued_to_date - dft1.total_dividends_issued_to_date as dividends_issued_in_1_year
FROM dividend_fact_table dft1
INNER JOIN dividend_fact_table dft2
ON (
	dft1.company_id = dft2.company_id
	AND dft2.date_id - 365 = dft1.date_id
)
INNER JOIN company_dimension cd
ON dft1.company_id = cd.company_id
ORDER BY dividends_issued_in_1_year DESC
LIMIT 1;

--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
-- QUERY THREE: Company with the single-day highest stock price
-- The query shows that "Booking Holdings Inc." had the highest individual stock price (up to 2026-01-02, the limit of this dataset)
-- This would be surprising to most peopel because they would assume it would be Google or Apple or Nvidia.
-- This is a common misconception that high stock price correlates with high market capitulation. 
-- Companies can inflate their stock price by never splitting their stock, stock buy backs, and other mechanisms.
SELECT cd.company_name, MAX(stock_price)  max_stock_price
FROM performance_fact_table pft 
INNER JOIN company_dimension cd 
ON cd.company_id = pft.company_id 
GROUP BY cd.company_name
ORDER BY max_stock_price DESC
LIMIT 1;


--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
-- QUERY FOUR: Average time a company has been in the S&P Index (by sector)
-- The query below shows interesting trends in the average duration a company has been in the S&P 500 index.
-- The query shows that real estate companies and technology companies tend to have the highest turnover in the index, while energy and
--     industrial companies tend to last longer.
-- You could LOOSELY extrapolate this to companies outside of the index, indicating tech and real estate companies, even the smaller ones, fail more.
-- NOTE: Survivorship bias in the index, merges and aquisitions, means any conclusions need to have an asterisk placed next to them. 

SELECT sd.sector_name, TRUNC(AVG(index_membership_duration_days), 2) as average_index_membership_duration_days
FROM ( -- Nested query that calculates how long each company has been in the S&P 500 index
	SELECT pft.company_id, pft.sector_id, MAX(date_id) - MIN(date_id) as index_membership_duration_days
	FROM performance_fact_table pft
	GROUP BY pft.company_id, pft.sector_id
) as temp_table
INNER JOIN sector_dimension sd
ON temp_table.sector_id = sd.sector_id
GROUP BY sector_name
ORDER BY average_index_membership_duration_days;





--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
-- QUERY FIVE: Average trading volume by sector
-- Astonishing results here, the number of tech stocks traded in the S&P 500 nearly outnumber the rest of the index combined.
-- While there are only 87 technology companies in the S&P 500, they account for nearly HALF of all stockt trades.
-- This can be attributed to the absolute size of these companies (they account for 38% of the weight of the index).
SELECT sd.sector_name, TRUNC(AVG(pft.volume), 2) as average_volume
FROM performance_fact_table pft
INNER JOIN sector_dimension sd
ON pft.sector_id = sd.sector_id
GROUP BY sector_name
ORDER BY average_volume DESC;


--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
-- QUERY SIX: Company with the single-best week (biggest return from Monday to Friday)
-- Theres an awesome story behind this one:
-- During the start of the dot com crash (Marsh 2000), NVIDIA stock suffered some of the highest volitility ever measured.
-- On Monday, 3/6/2000, the stock was worth $0.12, but on Friday, 3/10/2000, the stock was worth $0.25

-- From a technical perspective, this query is cool because we can leverage the date_dimension table to check days of the week quickly,
--     as well as do quick diffs between dates leveraging the date_id.

SELECT 
	cd.company_name
	, make_date(dd1.year, dd1.month, dd1.day) week_starting
	, pft1.stock_price monday_price
	, pft2.stock_price friday_price
	, (pft2.stock_price - pft1.stock_price)/pft1.stock_price price_diff_percentage
FROM performance_fact_table pft1
INNER JOIN performance_fact_table pft2
ON pft1.company_id = pft2.company_id AND pft2.date_id - pft1.date_id = 4 -- NOTE: Since dates are sequential in the dates table, id+4 means 4 days later.
INNER JOIN company_dimension cd 
ON pft1.company_id = cd.company_id
INNER JOIN date_dimension dd1
ON (pft1.date_id = dd1.date_id AND dd1.day_of_week = 1) -- Monday
INNER JOIN date_dimension dd2
ON (pft2.date_id = dd2.date_id AND dd2.day_of_week = 5) -- Friday
ORDER BY price_diff_percentage DESC;

