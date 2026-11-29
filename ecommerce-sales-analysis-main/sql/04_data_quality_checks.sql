-- data quality checks before doing any analysis (nothing gets changed here)
\pset footer off

\echo '\n1. order status'
SELECT order_status,
       COUNT(*) AS orders,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct
FROM orders
GROUP BY order_status
ORDER BY orders DESC;

\echo '\n2. missing dates'
SELECT COUNT(*) - COUNT(order_approved_at)             AS missing_approved,
       COUNT(*) - COUNT(order_delivered_carrier_date)  AS missing_to_carrier,
       COUNT(*) - COUNT(order_delivered_customer_date) AS missing_delivered,
       COUNT(*) FILTER (WHERE order_status = 'delivered'
                          AND order_delivered_customer_date IS NULL) AS delivered_but_no_date
FROM orders;

\echo '\n3. dates that are in the wrong order'
SELECT COUNT(*) FILTER (WHERE order_approved_at < order_purchase_timestamp)                AS approved_before_purchase,
       COUNT(*) FILTER (WHERE order_delivered_carrier_date < order_purchase_timestamp)     AS shipped_before_purchase,
       COUNT(*) FILTER (WHERE order_delivered_customer_date < order_purchase_timestamp)    AS delivered_before_purchase,
       COUNT(*) FILTER (WHERE order_delivered_customer_date < order_delivered_carrier_date) AS delivered_before_shipped
FROM orders;

\echo '\n4. orders with no items, payment or review'
SELECT COUNT(*) FILTER (WHERE i.order_id IS NULL) AS orders_without_items,
       COUNT(*) FILTER (WHERE p.order_id IS NULL) AS orders_without_payment,
       COUNT(*) FILTER (WHERE r.order_id IS NULL) AS orders_without_review
FROM orders o
LEFT JOIN (SELECT DISTINCT order_id FROM order_items) i ON i.order_id = o.order_id
LEFT JOIN (SELECT DISTINCT order_id FROM payments)    p ON p.order_id = o.order_id
LEFT JOIN (SELECT DISTINCT order_id FROM reviews)     r ON r.order_id = o.order_id;

-- what status are the orders with no items?
SELECT o.order_status, COUNT(*) AS orders_without_items
FROM orders o
WHERE NOT EXISTS (SELECT 1 FROM order_items i WHERE i.order_id = o.order_id)
GROUP BY o.order_status
ORDER BY 2 DESC;

\echo '\n5. duplicate reviews'
SELECT COUNT(*)                            AS review_rows,
       COUNT(DISTINCT review_id)           AS unique_review_ids,
       COUNT(DISTINCT order_id)            AS orders_reviewed,
       COUNT(*) - COUNT(DISTINCT order_id) AS extra_reviews_on_same_order
FROM reviews;

\echo '\n6. missing or untranslated categories'
SELECT COUNT(*) FILTER (WHERE p.product_category_name IS NULL) AS no_category,
       COUNT(*) FILTER (WHERE p.product_category_name IS NOT NULL
                          AND t.product_category_name IS NULL) AS no_english_name,
       COUNT(*) FILTER (WHERE p.product_weight_g IS NULL)      AS no_weight
FROM products p
LEFT JOIN category_translation t ON t.product_category_name = p.product_category_name;

-- which categories don't have an english name
SELECT DISTINCT p.product_category_name
FROM products p
LEFT JOIN category_translation t ON t.product_category_name = p.product_category_name
WHERE p.product_category_name IS NOT NULL AND t.product_category_name IS NULL;

\echo '\n7. weird price / payment values'
SELECT (SELECT COUNT(*) FROM order_items WHERE price <= 0)                   AS items_zero_price,
       (SELECT COUNT(*) FROM order_items WHERE freight_value = 0)            AS items_free_shipping,
       (SELECT COUNT(*) FROM payments    WHERE payment_value = 0)            AS payments_zero_value,
       (SELECT COUNT(*) FROM payments    WHERE payment_type = 'not_defined') AS payments_type_unknown,
       (SELECT COUNT(*) FROM payments    WHERE payment_installments = 0)     AS payments_zero_instalments;

-- does the amount paid match price + freight? (allowing BRL 1 difference)
WITH item_totals AS (
    SELECT order_id, SUM(price + freight_value) AS items_total
    FROM order_items GROUP BY order_id
), pay_totals AS (
    SELECT order_id, SUM(payment_value) AS paid_total
    FROM payments GROUP BY order_id
)
SELECT COUNT(*) AS orders_compared,
       COUNT(*) FILTER (WHERE ABS(paid_total - items_total) > 1) AS mismatched_orders
FROM item_totals JOIN pay_totals USING (order_id);

\echo '\n8. orders per month'
SELECT TO_CHAR(DATE_TRUNC('month', order_purchase_timestamp), 'YYYY-MM') AS month,
       COUNT(*) AS orders
FROM orders
GROUP BY 1
ORDER BY 1;

\echo '\n9. customer_id vs customer_unique_id'
SELECT COUNT(DISTINCT customer_id)        AS customer_ids,
       COUNT(DISTINCT customer_unique_id) AS unique_customers
FROM customers;
