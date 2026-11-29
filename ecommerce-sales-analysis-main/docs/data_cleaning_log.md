# Data Cleaning Log

Checks: [`sql/04_data_quality_checks.sql`](../sql/04_data_quality_checks.sql) (results in [`output/04_data_quality_checks.txt`](../output/04_data_quality_checks.txt))
Cleaned views: [`sql/05_clean_views.sql`](../sql/05_clean_views.sql)

**Principle:** the raw tables are never modified. All cleaning happens in three views (`v_orders`, `v_items`, `v_reviews`), so every decision is visible and reversible.

## What the checks found and what I decided

| # | Issue found | Size | Decision | Why |
|---|---|---:|---|---|
| 1 | Orders not delivered (shipped, cancelled, unavailable, etc.) | 2,963 (3.0%) | Delivery and review analysis uses delivered orders only (`is_delivered`) | Undelivered orders have no delivery time and their revenue was not realised |
| 2 | Status "delivered" but no delivery date | 8 | Excluded from delivery analysis | Delivery time can't be calculated |
| 3 | Shipped to carrier *before* purchase | 166 | Kept; carrier date not used | Data-entry error in a column the analysis doesn't need |
| 3 | Delivered to customer *before* reaching the carrier | 23 | Kept | Delivery time uses purchase → customer, which is still valid |
| 4 | Orders with no items | 775 | Count as zero revenue | 603 were "unavailable" and 164 "cancelled", so nothing was sold |
| 4 | Orders with no review | 768 | Excluded only from the review question | Can't compare scores without one |
| 5 | Orders with more than one review | 551 extra rows | Keep the most recent review per order (`v_reviews`) | One order should count once in average scores |
| 6 | Products with no category | 610 | Labelled `unknown` | Keeps their revenue in totals without guessing a category |
| 6 | Categories missing from the translation table | 2 (13 products) | Translated manually | `pc_gamer`, `portateis_cozinha_e_preparadores_de_alimentos` |
| 7 | Items with free shipping | 383 | Kept | Valid business case, not an error |
| 7 | Payments of 0, type `not_defined`, or 0 instalments | 9 / 3 / 2 | Kept | Too few to affect results; likely vouchers or system entries |
| 7 | Payment total ≠ items + freight (by > BRL 1) | 249 of 98,665 (0.25%) | Revenue based on item prices, not payments | Item prices are consistent across tables; payments include vouchers and instalment interest |
| 8 | Months with very few orders: Sep–Dec 2016 (329 total, none in Nov) and Sep–Oct 2018 (20) | 349 | Trend analysis uses **Jan 2017 – Aug 2018** (20 full months) | Partial months would show fake drops and spikes |
| — | `customer_id` is new for every order | 99,441 IDs vs 96,096 people | Use `customer_unique_id` for repeat customers | Using `customer_id` would show zero repeat buyers |

## Result after cleaning

Verified in [`output/05_clean_views.txt`](../output/05_clean_views.txt):

| Measure | Value |
|---|---:|
| Orders in the analysis window (Jan 2017 – Aug 2018) | 99,092 |
| Delivered orders in the window | 96,203 |
| Delivered orders with a review (for the review question) | 95,560 |
| Reviews after removing duplicates | 98,673 (one per order) |
| Categories (English) | 74 |
| Items with unknown category | 1,603 of 112,650 (1.4%) |
| Delivery time: median / average | 10.2 / 12.5 days |
| Delivery time: fastest / slowest | 0.5 / 209.6 days |
| Delivered late (after the promised date) | 6.8% |

## Definitions used in the analysis

- **Revenue** = sum of item prices (freight reported separately), in Brazilian reais (BRL)
- **Delivery time** = purchase → delivered to customer, in days
- **Late** = delivered after the estimated delivery date shown to the customer
- **Analysis window** = orders purchased 1 Jan 2017 – 31 Aug 2018
