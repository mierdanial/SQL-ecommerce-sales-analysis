-- load the csv files from kaggle
-- run from the project folder: psql -d olist -f sql/02_load_data.sql
-- load order matters because of the foreign keys

SET client_encoding = 'UTF8';  -- some names have portuguese accents

\copy customers            FROM 'data/raw/olist_customers_dataset.csv'      WITH (FORMAT csv, HEADER true)
\copy sellers              FROM 'data/raw/olist_sellers_dataset.csv'        WITH (FORMAT csv, HEADER true)
\copy category_translation FROM 'data/raw/product_category_name_translation.csv' WITH (FORMAT csv, HEADER true)
\copy products             FROM 'data/raw/olist_products_dataset.csv'       WITH (FORMAT csv, HEADER true)
\copy orders               FROM 'data/raw/olist_orders_dataset.csv'         WITH (FORMAT csv, HEADER true)
\copy order_items          FROM 'data/raw/olist_order_items_dataset.csv'    WITH (FORMAT csv, HEADER true)
\copy payments             FROM 'data/raw/olist_order_payments_dataset.csv' WITH (FORMAT csv, HEADER true)
\copy reviews              FROM 'data/raw/olist_order_reviews_dataset.csv'  WITH (FORMAT csv, HEADER true)
\copy geolocation          FROM 'data/raw/olist_geolocation_dataset.csv'    WITH (FORMAT csv, HEADER true)
