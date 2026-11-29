-- cleaned views used for the analysis, raw tables stay as they are
-- see docs/data_cleaning_log.md for why
\pset footer off

-- some orders have more than one review, keep the latest one
CREATE OR REPLACE VIEW v_reviews AS
SELECT DISTINCT ON (order_id)
       order_id,
       review_id,
       review_score,
       review_creation_date,
       review_answer_timestamp
FROM reviews
ORDER BY order_id, review_answer_timestamp DESC NULLS LAST, review_creation_date DESC;

-- items with english category names
-- products with no category -> 'unknown', and 2 categories missing from the translation table added by hand
CREATE OR REPLACE VIEW v_items AS
SELECT i.order_id,
       i.order_item_id,
       i.product_id,
       i.seller_id,
       s.seller_state,
       COALESCE(t.product_category_name_english,
                CASE p.product_category_name
                     WHEN 'pc_gamer' THEN 'pc_gamer'
                     WHEN 'portateis_cozinha_e_preparadores_de_alimentos' THEN 'portable_kitchen_food_preparers'
                END,
                'unknown') AS category,
       i.price,
       i.freight_value
FROM order_items i
JOIN products p ON p.product_id = i.product_id
JOIN sellers s  ON s.seller_id  = i.seller_id
LEFT JOIN category_translation t ON t.product_category_name = p.product_category_name;

-- one row per order with everything needed for the questions
-- only using jan 2017 - aug 2018, the months before/after barely have any orders
-- days_vs_estimate > 0 means it arrived late
CREATE OR REPLACE VIEW v_orders AS
WITH item_totals AS (
    SELECT order_id,
           COUNT(*)           AS items,
           SUM(price)         AS product_revenue,
           SUM(freight_value) AS freight
    FROM order_items
    GROUP BY order_id
)
SELECT o.order_id,
       c.customer_unique_id,
       c.customer_state,
       o.order_status,
       o.order_purchase_timestamp                                   AS purchased_at,
       DATE_TRUNC('month', o.order_purchase_timestamp)::date        AS purchase_month,
       (o.order_purchase_timestamp >= '2017-01-01'
        AND o.order_purchase_timestamp <  '2018-09-01')             AS in_analysis_window,
       (o.order_status = 'delivered'
        AND o.order_delivered_customer_date IS NOT NULL)            AS is_delivered,
       o.order_delivered_customer_date                              AS delivered_at,
       o.order_estimated_delivery_date::date                        AS estimated_date,
       CASE WHEN o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
            THEN ROUND(EXTRACT(EPOCH FROM o.order_delivered_customer_date - o.order_purchase_timestamp) / 86400.0, 1)
       END                                                          AS delivery_days,
       CASE WHEN o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
            THEN o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date
       END                                                          AS days_vs_estimate,
       CASE WHEN o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
            THEN o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date
       END                                                          AS is_late,
       COALESCE(it.items, 0)                                        AS items,
       COALESCE(it.product_revenue, 0)                              AS product_revenue,
       COALESCE(it.freight, 0)                                      AS freight,
       r.review_score
FROM orders o
JOIN customers c         ON c.customer_id = o.customer_id
LEFT JOIN item_totals it ON it.order_id   = o.order_id
LEFT JOIN v_reviews r    ON r.order_id    = o.order_id;


-- checking the views

\echo '\nrow counts'
SELECT (SELECT COUNT(*) FROM v_orders)  AS v_orders,
       (SELECT COUNT(*) FROM v_items)   AS v_items,
       (SELECT COUNT(*) FROM v_reviews) AS v_reviews;

\echo '\norders left after filtering'
SELECT COUNT(*) AS all_orders,
       COUNT(*) FILTER (WHERE in_analysis_window) AS in_window,
       COUNT(*) FILTER (WHERE in_analysis_window AND is_delivered) AS delivered_in_window,
       COUNT(*) FILTER (WHERE in_analysis_window AND is_delivered
                          AND review_score IS NOT NULL) AS delivered_with_review_in_window
FROM v_orders;

\echo '\ndelivery times (days)'
SELECT MIN(delivery_days) AS fastest,
       PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY delivery_days) AS median,
       ROUND(AVG(delivery_days), 1) AS average,
       MAX(delivery_days) AS slowest,
       ROUND(100.0 * AVG(is_late::int), 1) AS pct_late
FROM v_orders
WHERE is_delivered AND in_analysis_window;

\echo '\ncategories'
SELECT COUNT(DISTINCT category) AS categories,
       COUNT(*) FILTER (WHERE category = 'unknown') AS items_unknown_category
FROM v_items;
