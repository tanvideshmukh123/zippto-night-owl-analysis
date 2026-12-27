# Zippto Night Owl — Analysis Report

## Executive decision
**Do not scale midnight–4 AM as currently priced.** The night segment is contribution-negative at **₹-24.36 per delivered order**, versus **₹94.88** for day orders. Night demand is only **16.89%** of since-launch delivered orders, and the free-delivery treatment increases night frequency but reduces contribution per assigned user. Run a targeted redesign/pilot (higher basket thresholds, delivery fee or surge pricing, tighter service area) before expansion.

## Data and methodology
- Raw rows: 340,249; distinct order IDs: 336,547; duplicate rows removed: 3,702 (deduplicate by `order_id`, prefer app/IST row when both source systems represent the same order).
- Test rows: 917 raw rows; 900 distinct test orders removed after deduplication.
- UTC-stamped raw rows: 102,224; convert UTC timestamps to Asia/Kolkata; app timestamps are treated as IST.
- City labels standardized across 102,359 noncanonical city rows.
- Refund rows retained separately and linked by parent order ID (`-R` suffix); refunded GMV is subtracted from GMV and merchandise gross-margin revenue.
- Clean delivered orders: 316,981. Since launch delivered orders: 173,726. Launch window: 2026-09-28 to 2026-11-22 (56 days).
- Store cost: 16 night-enabled stores × 56 nights × ₹2,300 = ₹2,060,800, including store-nights with no orders. For city-level and overall night margin, this fixed cost is allocated over that city's/all night delivered orders.
- Net revenue per order = 22% × (GMV − discount − refunded GMV) + delivery fee. Contribution = net revenue − hour-specific rider cost − ₹7 packaging − allocated night-store cost.

## The 12 business questions
See `answers.csv` for each answer and its query. Key results:
- Net GMV leaders: Bengaluru ₹32,123,772; Mumbai ₹29,164,027.
- Night AOV ₹475.08 vs day ₹575.30; on-time night 80.31% vs day 66.58%.
- Night repeat rate 85.72%; refund rate night 2.72% vs day 1.81%.
- Worst night city margin: Hyderabad at ₹-54.67/order.

## Experiment readout (intention-to-treat)
Assignment: 21,098 free-delivery and 20,902 control users. City balance test: chi-square p=0.492 (no detectable city imbalance).
- Night orders per assigned user: free 0.7467, control 0.6501; lift **14.85%**. Difference 0.0966 orders/user (95% CI 0.0670 to 0.1262; Welch p=1.66e-10).
- All-order frequency/user: difference 0.1292 (95% CI 0.0635 to 0.1949; p=0.000115).
- Overall conversion: difference 0.041 percentage points (95% CI -0.546 to 0.628; p=0.891).
- User-average AOV among ordering users: difference ₹2.38 (95% CI ₹-1.01 to ₹5.76; p=0.169).
- Mean contribution per order among ordering users: difference ₹-3.49 (95% CI ₹-4.49 to ₹-2.49; p=7.5e-12).
- Total contribution per assigned user: difference ₹-14.47 (95% CI ₹-20.60 to ₹-8.35; p=3.68e-06).
- Novelty: weekly free-delivery lift in night orders/user starts at 36.6% in week 1 and ends at -0.0% in week 8. Effect decays sharply; week 8 is effectively flat.

## CFO memo (one page)
**Decision:** pause broad night expansion; redesign economics and test again.

**Evidence**
1. Night orders are 16.9% of delivered demand since launch, but lose ₹24.36 per order on average; day orders earn ₹94.88.
2. Fixed night-store overhead is ₹2,060,800 across the 56-night launch window (16 enabled stores), including nights with zero demand. Hyderabad has the weakest city-level night contribution at ₹-54.67/order.
3. Free delivery lifts night orders/user by 14.9% (statistically significant), but does not improve conversion materially (p=0.891) and lowers total contribution/user by ₹14.47 (p=3.68e-06). Weekly lift fades to ~0% by week 8.

**Risks / caveats:** This is an 8-week post-launch readout; assignment appears balanced by city but full pre-treatment balance and exposure compliance should be checked. Per-order store-cost allocation is sensitive to the fixed-cost allocation rule. Refund timing/linkage and timestamp source conventions should be validated with operations. The experiment's frequency lift is not equivalent to profitable incremental demand.

## AI judgment
AI assisted with code scaffolding, SQL drafting and checking edge cases. All figures were recomputed from the supplied CSVs with deterministic pandas transformations and cross-checked against grouped totals. A first-pass timestamp parser was too slow and was replaced with vectorized UTC/IST parsing; this is an example of an implementation issue caught and corrected rather than trusted blindly.
