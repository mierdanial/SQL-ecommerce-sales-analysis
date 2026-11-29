-- 06_business_questions.sql
-- Business questions, run on the cleaned views.
-- Scope for every question: delivered orders purchased Jan 2017 - Aug 2018
-- (in_analysis_window AND is_delivered). Money is in Brazilian reais (BRL).
\pset footer off

-- ==================================================================
\echo '\n== Q1a: Monthly orders, revenue and month-on-month growth =='
-- ==================================================================
WITH monthly AS (
    SELECT purchase_month,
           COUNT(*)             AS orders,
           SUM(product_revenue) AS revenue
    FROM v_orders
    WHERE in_analysis_window AND is_delivered
    GROUP BY purchase_month
)
SELECT TO_CHAR(purchase_month, 'YYYY-MM')                      AS month,
       orders,
       ROUND(revenue)                                          AS revenue,
       ROUND(revenue / orders, 2)                              AS avg_order_value,
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY purchase_month))
                   / LAG(revenue) OVER (ORDER BY purchase_month), 1) AS revenue_growth_pct
FROM monthly
ORDER BY purchase_month;

\echo '\n== Q1b: Same 8 months, year on year (Jan-Aug 2017 vs Jan-Aug 2018) =='
-- EXTRACT(MONTH ...) <= 8 keeps Jan-Aug in both years so the comparison is fair.
SELECT EXTRACT(YEAR FROM purchase_month)::int  AS year,
       COUNT(*)                                AS orders,
       ROUND(SUM(product_revenue))             AS revenue,
       ROUND(SUM(product_revenue) / COUNT(*), 2) AS avg_order_value
FROM v_orders
WHERE in_analysis_window AND is_delivered
  AND EXTRACT(MONTH FROM purchase_month) <= 8
GROUP BY 1
ORDER BY 1;

-- ==================================================================
\echo '\n== Q2: Top 10 product categories by revenue =='
-- ==================================================================
WITH category_sales AS (
    SELECT i.category,
           COUNT(DISTINCT i.order_id) AS orders,
           SUM(i.price)               AS revenue,
           AVG(i.price)               AS avg_item_price
    FROM v_items i
    JOIN v_orders o ON o.order_id = i.order_id
    WHERE o.in_analysis_window AND o.is_delivered
    GROUP BY i.category
)
SELECT RANK() OVER (ORDER BY revenue DESC)                                   AS rank,
       category,
       orders,
       ROUND(revenue)                                                        AS revenue,
       ROUND(100 * revenue / SUM(revenue) OVER (), 1)                        AS pct_of_revenue,
       ROUND(100 * SUM(revenue) OVER (ORDER BY revenue DESC) / SUM(revenue) OVER (), 1) AS cumulative_pct,
       ROUND(avg_item_price, 2)                                              AS avg_item_price
FROM category_sales
ORDER BY revenue DESC
LIMIT 10;

-- ==================================================================
\echo '\n== Q3a: Do late deliveries get worse reviews? =='
-- ==================================================================
SELECT CASE WHEN is_late THEN 'Late' ELSE 'On time or early' END        AS delivery,
       COUNT(*)                                                          AS orders,
       ROUND(AVG(review_score), 2)                                       AS avg_review,
       ROUND(100.0 * COUNT(*) FILTER (WHERE review_score = 1) / COUNT(*), 1) AS pct_1_star,
       ROUND(100.0 * COUNT(*) FILTER (WHERE review_score = 5) / COUNT(*), 1) AS pct_5_star
FROM v_orders
WHERE in_analysis_window AND is_delivered AND review_score IS NOT NULL
GROUP BY 1
ORDER BY 1 DESC;

\echo '\n== Q3b: The later the delivery, the lower the score? (days vs promised date) =='
SELECT CASE
           WHEN days_vs_estimate <= -8 THEN '1. 8+ days early'
           WHEN days_vs_estimate <= -1 THEN '2. 1-7 days early'
           WHEN days_vs_estimate =   0 THEN '3. On the promised day'
           WHEN days_vs_estimate <=  3 THEN '4. 1-3 days late'
           WHEN days_vs_estimate <=  7 THEN '5. 4-7 days late'
           WHEN days_vs_estimate <= 14 THEN '6. 8-14 days late'
           ELSE                             '7. 15+ days late'
       END                                                               AS delivery_vs_promise,
       COUNT(*)                                                          AS orders,
       ROUND(AVG(review_score), 2)                                       AS avg_review,
       ROUND(100.0 * COUNT(*) FILTER (WHERE review_score = 1) / COUNT(*), 1) AS pct_1_star
FROM v_orders
WHERE in_analysis_window AND is_delivered AND review_score IS NOT NULL
GROUP BY 1
ORDER BY 1;

-- ==================================================================
\echo '\n== Q4a: What share of customers buy again? =='
-- customer_id changes with every order, so count per customer_unique_id.
-- ==================================================================
WITH per_customer AS (
    SELECT customer_unique_id,
           COUNT(*)             AS orders,
           SUM(product_revenue) AS revenue
    FROM v_orders
    WHERE in_analysis_window AND is_delivered
    GROUP BY customer_unique_id
)
SELECT COUNT(*)                                                                 AS customers,
       COUNT(*) FILTER (WHERE orders >= 2)                                      AS repeat_customers,
       ROUND(100.0 * COUNT(*) FILTER (WHERE orders >= 2) / COUNT(*), 1)         AS repeat_pct,
       ROUND(100 * SUM(revenue) FILTER (WHERE orders >= 2) / SUM(revenue), 1)   AS pct_revenue_from_repeat
FROM per_customer;

\echo '\n   ...how many orders each customer placed'
WITH per_customer AS (
    SELECT customer_unique_id, COUNT(*) AS orders
    FROM v_orders
    WHERE in_analysis_window AND is_delivered
    GROUP BY customer_unique_id
)
SELECT CASE WHEN orders >= 4 THEN '4+' ELSE orders::text END AS orders_per_customer,
       COUNT(*)                                             AS customers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)   AS pct
FROM per_customer
GROUP BY 1
ORDER BY 1;

-- ==================================================================
\echo '\n== Q5: Sales and delivery by customer state (top 10 by revenue, then the 5 slowest) =='
-- ==================================================================
WITH by_state AS (
    SELECT customer_state,
           COUNT(*)                                                       AS orders,
           SUM(product_revenue)                                           AS revenue,
           PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY delivery_days)     AS median_delivery_days,
           AVG(is_late::int)                                              AS late_share,
           AVG(review_score)                                              AS avg_review
    FROM v_orders
    WHERE in_analysis_window AND is_delivered
    GROUP BY customer_state
)
SELECT customer_state                                     AS state,
       orders,
       ROUND(revenue)                                     AS revenue,
       ROUND(100 * revenue / SUM(revenue) OVER (), 1)     AS pct_of_revenue,
       ROUND(median_delivery_days::numeric, 1)            AS median_days,
       ROUND(100 * late_share, 1)                         AS pct_late,
       ROUND(avg_review, 2)                               AS avg_review
FROM by_state
ORDER BY revenue DESC
LIMIT 10;

\echo '\n   ...the 5 slowest states (median delivery days)'
SELECT customer_state                                                           AS state,
       COUNT(*)                                                                 AS orders,
       ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY delivery_days))::numeric, 1) AS median_days,
       ROUND(100 * AVG(is_late::int), 1)                                        AS pct_late,
       ROUND(AVG(review_score), 2)                                              AS avg_review
FROM v_orders
WHERE in_analysis_window AND is_delivered
GROUP BY customer_state
ORDER BY median_days DESC
LIMIT 5;

-- ==================================================================
\echo '\n== Q6a: How do customers pay? =='
-- One order can use several payment types, so % of orders can add up to over 100.
-- ==================================================================
WITH scope AS (
    SELECT order_id FROM v_orders WHERE in_analysis_window AND is_delivered
)
SELECT p.payment_type,
       COUNT(DISTINCT p.order_id)                                                    AS orders,
       ROUND(100.0 * COUNT(DISTINCT p.order_id) / (SELECT COUNT(*) FROM scope), 1)   AS pct_of_orders,
       ROUND(SUM(p.payment_value))                                                   AS amount_paid,
       ROUND(100 * SUM(p.payment_value) / SUM(SUM(p.payment_value)) OVER (), 1)      AS pct_of_amount
FROM payments p
JOIN scope s ON s.order_id = p.order_id
GROUP BY p.payment_type
ORDER BY amount_paid DESC;

\echo '\n   ...credit card instalments: do bigger purchases get split into more payments?'
SELECT CASE
           WHEN p.payment_installments <= 1  THEN '1. Paid in full'
           WHEN p.payment_installments <= 3  THEN '2. 2-3 instalments'
           WHEN p.payment_installments <= 6  THEN '3. 4-6 instalments'
           WHEN p.payment_installments <= 10 THEN '4. 7-10 instalments'
           ELSE                                   '5. 11+ instalments'
       END                                                   AS instalments,
       COUNT(*)                                              AS payments,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)    AS pct,
       ROUND(AVG(p.payment_value), 2)                        AS avg_payment
FROM payments p
JOIN v_orders o ON o.order_id = p.order_id
WHERE o.in_analysis_window AND o.is_delivered
  AND p.payment_type = 'credit_card'
GROUP BY 1
ORDER BY 1;
