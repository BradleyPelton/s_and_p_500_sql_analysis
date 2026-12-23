-- AUTHOR: Bradley Pelton
-- SUBJECT: Final Project - ETL Script
-- DATE: 2026-12-23
-- COURSE: COMPSCIX409.1-032
-- SUMMARY: Creating an optional document to show all of my DDL scripts for creating and populating my analytical database.



-- STEP 1: Create Dimension Tables
--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
-- Company
DROP TABLE IF EXISTS company_dimension;
CREATE TABLE company_dimension (
	company_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
	company_name VARCHAR(50),
	ticker_symbol VARCHAR(5),
	country VARCHAR(50)
);


INSERT INTO company_dimension (company_name, ticker_symbol, country)
SELECT DISTINCT(sm."Name"), sm."Ticker", 'USA'
from sp500_master sm;

--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
-- Sector
DROP TABLE IF EXISTS sector_dimension;
CREATE TABLE sector_dimension (
	sector_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
	sector_name VARCHAR(25)
);

INSERT INTO sector_dimension (sector_name)
SELECT DISTINCT(sm."Sector")
FROM sp500_master sm;

--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
-- Industry
DROP TABLE IF EXISTS industry_dimension;
CREATE TABLE industry_dimension (
	industry_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
	industry_name VARCHAR(40)
);

INSERT INTO industry_dimension (industry_name)
SELECT DISTINCT(sm."Industry")
FROM sp500_master sm;

--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------

-- DateStamp
DROP TABLE IF EXISTS date_dimension;
CREATE TABLE date_dimension (
	date_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
	year smallint,
	month smallint,
	day smallint,
	quarter smallint,
	day_of_week smallint -- 0==sunday, 6==satuday
);

INSERT INTO date_dimension (year, month, day, quarter, day_of_week)
SELECT
    EXTRACT(YEAR FROM dateVal)::int,
    EXTRACT(MONTH FROM dateVal)::int,
    EXTRACT(DAY FROM dateVal)::int,
    EXTRACT(QUARTER FROM dateVal)::int,
    EXTRACT(DOW FROM dateVal)::int
FROM generate_series(
    TIMESTAMP '1970-01-01', -- NOTE: First day of the recorded data in this dataset (also epoch)
    TIMESTAMP '2026-02-20', -- NOTE: the last day of recorded data in this dataset
    INTERVAL '1 day'
) AS dateVal;


--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
-- STEP 2: Create Fact Tables
--------------------------------------------------------------------------------------
-- performance_fact_table
DROP TABLE IF EXISTS performance_fact_table;
CREATE TABLE performance_fact_table (
	-- 
	company_id BIGINT REFERENCES company_dimension(company_id),
	sector_id BIGINT REFERENCES sector_dimension(sector_id),
	industry_id BIGINT REFERENCES industry_dimension(industry_id),
	date_id BIGINT REFERENCES date_dimension(date_id),
	-- 
	stock_price DOUBLE PRECISION, -- snapshot of the CURRENT price at the end of the day
	volume BIGINT                 -- total number of stock units traded in the day
);


INSERT INTO performance_fact_table (company_id, sector_id, industry_id, date_id, stock_price, volume)
SELECT
	cd.company_id,
	sd.sector_id,
	id.industry_id,
	dd.date_id,
	sm."Close", -- stock price at the end of the day
	sm."Volume" -- number of stock units traded this day
FROM sp500_master sm
INNER JOIN company_dimension cd ON sm."Name" = cd.company_name
INNER JOIN sector_dimension sd ON sm."Sector" = sd.sector_name
INNER JOIN industry_dimension id ON sm."Industry" = id.industry_name
INNER JOIN date_dimension dd ON (
	EXTRACT(YEAR FROM sm."Date")::int = dd.year
	AND  EXTRACT(MONTH FROM sm."Date")::int = dd.month
	AND  EXTRACT(DAY FROM sm."Date")::int = dd.day
	AND  EXTRACT(QUARTER FROM sm."Date")::int = dd.quarter
)

--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
-- dividend fact table
DROP TABLE IF EXISTS dividend_fact_table;
CREATE TABLE dividend_fact_table (
	-- 
	company_id BIGINT REFERENCES company_dimension(company_id),
	sector_id BIGINT REFERENCES sector_dimension(sector_id),
	industry_id BIGINT REFERENCES industry_dimension(industry_id),
	date_id BIGINT REFERENCES date_dimension(date_id),
	-- 
	total_dividends_issued_to_date DOUBLE PRECISION
);

INSERT INTO dividend_fact_table (company_id, sector_id, industry_id, date_id, total_dividends_issued_to_date)
SELECT
	cd.company_id,
	sd.sector_id,
	id.industry_id,
	dd.date_id,
    SUM(sm."Dividends") OVER(       -- Sum the dividends TO DATE/SO FAR, efficiently using a "window function". 
    	PARTITION BY cd.company_id  -- This took longer to get working than I would like to admit.
    	ORDER BY sm."Date"
    ) as dividend_total
FROM sp500_master sm
INNER JOIN company_dimension cd ON sm."Name" = cd.company_name
INNER JOIN sector_dimension sd ON sm."Sector" = sd.sector_name
INNER JOIN industry_dimension id ON sm."Industry" = id.industry_name
INNER JOIN date_dimension dd ON (
	EXTRACT(YEAR FROM sm."Date")::int = dd.year
	AND  EXTRACT(MONTH FROM sm."Date")::int = dd.month
	AND  EXTRACT(DAY FROM sm."Date")::int = dd.day
	AND  EXTRACT(QUARTER FROM sm."Date")::int = dd.quarter
)




