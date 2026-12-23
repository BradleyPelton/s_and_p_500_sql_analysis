AUTHOR: Bradley Pelton
SUBJECT: Final Project - Summary
DATE: 2026-12-23
COURSE: UC Berkeley Online - COMPSCIX409.1-032

### Summary
- This project creates an analytical database that analyzes historical S&P 500 Index data. I will outline the process below in how I 1.) created the star schema, 2.) ingested the raw data into staging tables, 3.) created the analytical database, and 4.) populated the analytical database.

### PART 1: Creating the Star Schema
- After finding a free dataset that I could use, I went about designing the star schema.
- The first fact table I created described the performance of individual companies. This data can be categorized as a "snapshot" of the company at a specific date.
- The dimension tables were pretty self explanatory since each company can be categorized into industry, sector, as well as the snapshot being described by it's date. 
- The first issue I ran into was that my dataset, while it contained historical snapshot data, it did not include any "accumulation" data points. All of the data I had was about the current stock price and company changes made THAT DAY.. While not a hard requirement for analytical databases, I decided to increase the complexity by adding an additional fact table that did include "accumulation" data points. I added the "Dividend Fact Table" which summed up all the dividends the company has issued up to the existing date. 

### PART 2: Ingesting Raw Data into Staging Tables
- Per your recommendation, I first ingested all of the raw data into staging tables instead of going directly from CSV to fact/dimension tables.
- I tried using the default import wizard in DBeaver to import my data into staging tables. It did a half-decent job of assigning columns and data types after debugging. 
- The first attempted ingestion import wizard threw an error for 90% of the rows (integer out of bounds). The "volume" (number of stock units traded) for some fo the rows exceeded 32 bit integer max value (2,832,345,600 > 2,147,483,647). I fixed this by switching the import wizard's inferred type of "integer" to "BIGINT". For some reason it also imported the data column as a string instead of date object, which I fixed.
- After massaging the data types, I was able to ingest the raw CSV data into DBeaver into a table called "sp500_master"

### PART 3: Creating the Analytical Database
- I used a postgres container to host my analytical database. I interact with Postgres through containers on a daily basis at work, so it felt natural.
- I pulled the latest official Postgres container from dockerhub (`docker pull postgres:latest`) and started the Postgres server by starting the container with (`docker run {{ARGUMENTS}} postgres`)
- One issue I had was when I was unable to establish a connection to my postgres container. The default port, 5432, was not responding. I had postgres installed locally years ago, but I have shifted to using containers for everything. The container and the local instance of postgres were fighting for the default port, 5432. I debugged the issue by switching the port number, seeing that that worked, and then killing the locally running postgres server on my machine in favor of the container approach.
- I wrote custom DDL commands to create each of my tables. Using the star schema as a basis, I added data types, foreign key relationships, and constraints to my `CREATE TABLE` commands.

### Part 4: Populating the Analytical Database
- To populate the analytical database, I wrote a custom ETL script which transformed the data from the staging table and loaded it into the analytical database.
- Loading the dimension tables was pretty straight forward as `SELECT DISTINCT()`.
- Loading the date dimension table was fun because I learned how to use the `generate_series` function to generate all the dates from (DATE_SET_START_DATE to DATA_SET_END_DATE), as well as postgres' cool "DOW" (day of week) and "QUARTER" extraction tools from date objects.
- Loading the fact tables was pretty complex. I had to write custom accumulation logic for the dividends fact table that leveraged the `FUNC() OVER ( PARTITION BY ORDER BY)` logic which I've never seen before. The interesting thing was that this felt very similar to lambda functions in other programming languages. I could have done in minutes with Java which took me a few hours to do in SQL, but most of that time was researching this new `FUNC() OVER` logic that I hadn't seen before. I kept running into issues where data was being accumulated for all companies instead of for each company. Adding the final `PARTITION` clause fixed my issue. I learned a lot of this new function 
- One issue I ran into was that stocks are not traded over the weekend, so there are dates in which there is no activity. Instead of creating the date dimension table with just the trading dates, I populated the table with EVERY day between 1970-1-1 and today. This meant I could not always assume there was trading data for each date when writing my queries.

### Bibliography
- I initially started analyzing S&P performance with this dataset, but it had a limited number of columns outside of the current stock price. https://www.kaggle.com/datasets/edudev-commons-org/s-and-p-500-complete-historical-dataset-50-years . This dataset also did not have data prior to the 2000s.
- The primary data set I used for this project https://www.kaggle.com/datasets/edudev-commons-org/s-and-p-500-complete-historical-dataset-50-years . This data set provided all of the historical data tracing back to 1970. This data set included a lot more miscellaneous data, including inflation data, unemployment data, GDP data, etc.





