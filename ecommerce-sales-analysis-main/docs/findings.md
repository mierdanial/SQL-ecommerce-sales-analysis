# Findings

Source: [`sql/06_business_questions.sql`](../sql/06_business_questions.sql) → results in [`output/06_business_questions.txt`](../output/06_business_questions.txt).
Scope: delivered orders purchased Jan 2017 – Aug 2018. Revenue = item prices in Brazilian reais (BRL).

## Key findings

### 1. Late delivery is the biggest driver of bad reviews (Q3)
- Late orders averaged **2.27 stars vs 4.29** for on-time orders.
- **53.8% of late orders got 1 star**, compared with 6.6% of on-time orders, about **8× more**.
- Even **1–3 days late** cuts the average to 3.29 and quadruples 1-star reviews (25.1%). At 4+ days late, most reviews are 1 star.
- 6.7% of reviewed orders were late (6,378 orders).

*Note: this shows a strong association, not proof of cause. Other factors (product quality, seller) may also play a part.*

### 2. Missing the promise hurts more than slow delivery (Q5)
- Remote northern states wait longest (**AM 25.9 days, AP 24.3 median**) yet keep high reviews (**4.24**) because few orders arrive after the promised date (2.8–3.0% late).
- **Rio de Janeiro (RJ)**, the #2 market with 13.3% of revenue, has a **12.1% late rate, 2.7× São Paulo's 4.5%**, and a lower review score (3.97 vs 4.25).
- **Alagoas (AL)** has the worst combination: 22.3 days, 21.5% late, 3.85 stars.

### 3. The business grew through more customers, not bigger baskets (Q1)
- Jan–Aug 2018 revenue was **BRL 7.22M vs 2.99M** in the same months of 2017: **+141%**.
- Orders grew by about the same (+140%), while average order value stayed flat (**BRL 136**).
- **November 2017 was the peak month** (BRL 988K, +52% on October), consistent with Black Friday promotions. Monthly revenue then levelled off at about BRL 0.83–0.98M through 2018.

### 4. Almost nobody buys twice (Q4)
- **97.0% of customers ordered only once**; just 3.0% came back.
- Repeat customers brought in only **5.5% of revenue**.

### 5. Revenue is concentrated in a few categories (Q2)
- The **top 10 of 74 categories make up 62.5% of revenue**.
- **Health & beauty** leads (9.3%). **Watches & gifts** is #2 with fewer orders but the highest average price (BRL 199).
- **Bed, bath & table** has the most orders (9,267) at a low average price (BRL 93).

### 6. Customers rely on credit-card instalments for bigger purchases (Q6)
- **Credit card: 77% of orders and 78.5% of the amount paid**; boleto (bank slip): 19.9% of orders.
- **Two-thirds (66.8%) of card payments are split into instalments.**
- Average payment rises with instalments: **BRL 96 when paid in full vs BRL 331 for 7–10 instalments** (3.5×).

## Recommendations

1. **Make delivery promises reliable.** Set more realistic estimated dates, starting with RJ, BA, AL and ES, where late rates are 10%+. The northern states show that customers accept long waits when the date is met.
2. **Act fast when an order will be late.** Since even 1–3 days late cuts reviews sharply, alert customers early and offer a small voucher when a delay is detected.
3. **Build repeat purchases.** With 97% one-time buyers, a post-purchase follow-up (for example, a discount on the second order) has a large untapped base.
4. **Plan for peak events.** Prepare stock and delivery capacity for November, the highest-revenue month, so the spike doesn't cause late deliveries.
5. **Keep instalments for higher-priced items.** They are linked to larger purchases; highlighting them in categories like watches & gifts could support sales.
