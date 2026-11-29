# E-Commerce Sales & Delivery Analysis

A SQL + Excel project I did to practise analysing a real dataset from start to finish. I used the Olist dataset from Kaggle, which has about 100k orders from a Brazilian online store between 2016 and 2018.

I loaded and cleaned the data in PostgreSQL, answered a few business questions with SQL, and then made a dashboard in Excel.

![dashboard](images/dashboard.png)

## What I wanted to find out

- How sales changed over time
- Which product categories sell the most
- Whether late deliveries affect review scores
- How many customers come back to buy again
- Which states have the most sales and the worst delivery times
- How people pay (card, boleto, instalments)

## Results

The biggest thing I found was how much late deliveries hurt reviews. On-time orders averaged 4.29 stars, but late orders averaged only 2.27, and more than half of the late ones got 1 star. Even being 1 to 3 days late brought the average down to 3.29.

What surprised me was that long delivery times on their own weren't the problem. Some states in the north wait 24 to 26 days but still give about 4.2 stars, because their orders mostly arrive by the date they were promised. Rio de Janeiro was late much more often than São Paulo (12.1% vs 4.5%) and had lower reviews.

Some other things:
- Revenue grew 141% from Jan–Aug 2017 to Jan–Aug 2018, but the average order value stayed around BRL 136, so the growth came from more orders, not bigger ones.
- 97% of customers only ordered once.
- The top 10 categories (out of 74) made up 62.5% of revenue. Health & beauty was the biggest.

More detail and my recommendations are in [docs/findings.md](docs/findings.md).

## How I did it

1. Created the 9 tables in PostgreSQL with primary and foreign keys and loaded the CSVs ([sql/01](sql/01_create_tables.sql), [sql/02](sql/02_load_data.sql)).
2. Checked data quality before doing any analysis: missing dates, duplicate reviews, orders with no items, months with very few orders, etc. I wrote down what I found and what I decided in [docs/data_cleaning_log.md](docs/data_cleaning_log.md), and made cleaned views instead of changing the raw tables ([sql/04](sql/04_data_quality_checks.sql), [sql/05](sql/05_clean_views.sql)).
3. Answered the questions in [sql/06](sql/06_business_questions.sql), using joins, CTEs and window functions like `LAG()` and `RANK()`.
4. Exported one table for Excel ([sql/07](sql/07_export_for_excel.sql)), loaded it with Power Query and built the dashboard with PivotTables, charts and slicers.

## Some problems I ran into

- At first it looked like nobody ever ordered twice. It turns out `customer_id` is different for every order, and the actual customer is `customer_unique_id`.
- 2016 and late 2018 only have a few orders, which made the monthly chart look like sales crashed. I only used Jan 2017 to Aug 2018 for trends.
- One order took 209 days to arrive, which pulls the average up, so I looked at the median delivery time (10.2 days) as well.
- In Excel, orders with more than one item were getting counted more than once. I fixed it by only putting the order count on the first item of each order.

## Next steps

If I come back to this, I'd like to look at whether late deliveries come from a small number of sellers, and maybe try making the dashboard in Power BI.

## Data

Olist Brazilian E-Commerce Public Dataset: https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce (CC BY-NC-SA 4.0). The CSV files aren't included here because of their size, so you'll need to download them from Kaggle.

## Running it

You'll need PostgreSQL and the dataset zip in your Downloads folder.

```
powershell -ExecutionPolicy Bypass -File .\setup.ps1
powershell -ExecutionPolicy Bypass -File .\run.ps1 sql\05_clean_views.sql
```

`setup.ps1` creates the database and loads the data. Then run 05, 06 and 07 with `run.ps1`; results are saved to the `output` folder. The Excel file is in `excel/`.
