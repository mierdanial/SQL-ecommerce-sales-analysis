-- 07_export_for_excel.sql
-- Flat table for the Excel dashboard -> data/processed/dashboard_data.csv
--
-- One row per ITEM sold, so category charts work. Order-level measures (order count,
-- late, review) are stored only on the order's first item (order_item_id = 1) and are 0
-- on the others, so summing them in a PivotTable counts each order once.
\pset footer off

CREATE OR REPLACE VIEW v_dashboard AS
WITH repeat_buyers AS (
    SELECT customer_unique_id, COUNT(*) AS orders
    FROM v_orders
    WHERE in_analysis_window AND is_delivered
    GROUP BY customer_unique_id
)
SELECT i.order_id,
       i.order_item_id,
       TO_CHAR(o.purchase_month, 'YYYY-MM')                 AS month,
       EXTRACT(YEAR FROM o.purchase_month)::int            AS year,
       o.customer_state                                    AS state,
       CASE
           WHEN o.customer_state IN ('AC','AP','AM','PA','RO','RR','TO')                THEN 'North'
           WHEN o.customer_state IN ('AL','BA','CE','MA','PB','PE','PI','RN','SE')      THEN 'Northeast'
           WHEN o.customer_state IN ('DF','GO','MT','MS')                               THEN 'Center-West'
           WHEN o.customer_state IN ('ES','MG','RJ','SP')                               THEN 'Southeast'
           WHEN o.customer_state IN ('PR','RS','SC')                                    THEN 'South'
       END                                                 AS region,
       i.category,
       i.price                                             AS revenue,
       i.freight_value                                     AS freight,
       CASE WHEN o.is_late THEN 'Late' ELSE 'On time' END  AS delivery_status,
       CASE
           WHEN o.days_vs_estimate <= -8 THEN '1. 8+ days early'
           WHEN o.days_vs_estimate <= -1 THEN '2. 1-7 days early'
           WHEN o.days_vs_estimate =   0 THEN '3. On the day'
           WHEN o.days_vs_estimate <=  3 THEN '4. 1-3 days late'
           WHEN o.days_vs_estimate <=  7 THEN '5. 4-7 days late'
           WHEN o.days_vs_estimate <= 14 THEN '6. 8-14 days late'
           ELSE                               '7. 15+ days late'
       END                                                 AS delivery_vs_promise,
       CASE WHEN rb.orders >= 2 THEN 'Repeat' ELSE 'One-time' END AS customer_type,
       -- order-level measures, counted once per order (on item 1 only)
       (i.order_item_id = 1)::int                                                       AS order_count,
       CASE WHEN i.order_item_id = 1 AND o.is_late THEN 1 ELSE 0 END                     AS late_order,
       CASE WHEN i.order_item_id = 1 THEN o.delivery_days ELSE 0 END                     AS delivery_days,
       CASE WHEN i.order_item_id = 1 AND o.review_score IS NOT NULL THEN 1 ELSE 0 END    AS reviewed_order,
       CASE WHEN i.order_item_id = 1 THEN COALESCE(o.review_score, 0) ELSE 0 END         AS review_points
FROM v_items i
JOIN v_orders o       ON o.order_id = i.order_id
JOIN repeat_buyers rb ON rb.customer_unique_id = o.customer_unique_id
WHERE o.in_analysis_window AND o.is_delivered;

\echo '\n== CHECK: each order counted exactly once, and totals match 06_business_questions =='
SELECT COUNT(*)                                  AS rows_items,
       COUNT(DISTINCT order_id)                  AS distinct_orders,
       SUM(order_count)                          AS orders_counted,
       ROUND(SUM(revenue))                       AS total_revenue,
       ROUND(SUM(review_points)::numeric / SUM(reviewed_order), 2) AS avg_review,
       ROUND(100.0 * SUM(late_order) / SUM(order_count), 1)        AS pct_late
FROM v_dashboard;

\echo '\n== Export =='
\copy (SELECT * FROM v_dashboard ORDER BY month, order_id, order_item_id) TO 'data/processed/dashboard_data.csv' WITH (FORMAT csv, HEADER true)
