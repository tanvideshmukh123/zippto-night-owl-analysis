-- DuckDB SQL starter for Zippto Night Owl.
-- Load raw CSVs as views first (paths relative to project root).
CREATE OR REPLACE VIEW raw_orders AS SELECT * FROM read_csv_auto('data/orders.csv', all_varchar=false);
CREATE OR REPLACE VIEW stores AS SELECT * FROM read_csv_auto('data/stores.csv');
CREATE OR REPLACE VIEW rider_cost AS SELECT * FROM read_csv_auto('data/cost_rider_by_hour.csv');
CREATE OR REPLACE VIEW assignments AS SELECT * FROM read_csv_auto('data/experiment_assignment.csv');

-- Normalize timestamps: app is IST; legacy_pos timestamps ending in Z are UTC.
CREATE OR REPLACE VIEW parsed AS
SELECT *,
  CASE WHEN right(created_at,1)='Z'
       THEN (CAST(try_cast(created_at AS TIMESTAMPTZ) AT TIME ZONE 'Asia/Kolkata' AS TIMESTAMP))
       ELSE CAST(created_at AS TIMESTAMP) END AS created_ist,
  CASE
    WHEN lower(trim(city)) IN ('bengaluru','bangalore','blr') THEN 'Bengaluru'
    WHEN lower(trim(city)) IN ('mumbai','bombay') THEN 'Mumbai'
    WHEN lower(trim(city)) IN ('gurugram','gurgaon') THEN 'Gurugram'
    WHEN lower(trim(city)) IN ('hyderabad','hyd') THEN 'Hyderabad'
  END AS city_clean
FROM raw_orders;

CREATE OR REPLACE VIEW deduped AS
SELECT * EXCLUDE(rn) FROM (
  SELECT *, row_number() OVER (PARTITION BY order_id ORDER BY CASE WHEN source_system='app' THEN 0 ELSE 1 END) rn
  FROM parsed
) WHERE rn=1 AND NOT is_test;

CREATE OR REPLACE VIEW refunds AS
SELECT regexp_replace(order_id,'-R$','') parent_order_id, SUM(abs(gmv)) refund_gmv
FROM deduped WHERE status='REFUNDED' GROUP BY 1;

CREATE OR REPLACE VIEW delivered AS
SELECT d.*, coalesce(r.refund_gmv,0) refund_gmv,
       extract(hour FROM created_ist)::INT hour_ist,
       (extract(hour FROM created_ist)::INT BETWEEN 0 AND 3) is_night,
       0.22*(gmv-discount-coalesce(r.refund_gmv,0))+delivery_fee net_revenue,
       rc.rider_cost_per_order rider_cost,
       7.0 packaging_cost
FROM deduped d
LEFT JOIN refunds r ON d.order_id=r.parent_order_id
LEFT JOIN rider_cost rc ON extract(hour FROM d.created_ist)::INT=rc.hour
WHERE d.status='DELIVERED';

CREATE OR REPLACE VIEW launch_delivered AS
SELECT * FROM delivered WHERE created_ist >= TIMESTAMP '2026-09-28 00:00:00';

-- Q1
SELECT count(*) delivered_orders_all_weeks FROM delivered;
-- Q2
SELECT city_clean, sum(gmv)-sum(refund_gmv) net_gmv
FROM launch_delivered GROUP BY 1 ORDER BY 2 DESC;
-- Q3-Q5, Q8-Q9
SELECT is_night, count(*) orders, 100.0*count(*)/sum(count(*)) over() share_pct,
       avg(gmv) aov,
       100.0*avg((delivered_minutes<=promised_minutes)::INT) on_time_pct,
       100.0*sum(refund_gmv)/sum(gmv) refund_rate_pct
FROM launch_delivered GROUP BY 1;
-- Q10-Q11
SELECT count(*)-count(DISTINCT order_id) duplicate_rows,
       count(*) FILTER (WHERE right(created_at,1)='Z') utc_stamped_rows
FROM raw_orders;
-- Q12
WITH night_by_user AS (
 SELECT customer_id, count(*) night_orders
 FROM launch_delivered WHERE is_night GROUP BY 1
)
SELECT a.experiment_group, sum(coalesce(n.night_orders,0))*1.0/count(*) night_orders_per_assigned_user
FROM assignments a LEFT JOIN night_by_user n USING(customer_id)
GROUP BY 1;
-- Contribution margin SQL needs the per-store-night cost schedule:
-- create all dates from 2026-09-28 through max(created_ist), cross join night_enabled stores,
-- aggregate 2,300 INR/store/night including zero-order store-nights, then allocate each city's
-- fixed cost across its night orders. See report.md for the exact allocation and totals.
