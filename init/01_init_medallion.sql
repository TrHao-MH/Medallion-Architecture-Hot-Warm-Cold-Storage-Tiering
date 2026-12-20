CREATE DATABASE IF NOT EXISTS bronze;
CREATE DATABASE IF NOT EXISTS silver;
CREATE DATABASE IF NOT EXISTS gold;

CREATE TABLE bronze.raw_orders
(
    order_id    String,
    customer_id String,
    category    String,
    amount      Float64,
    status      String,
    event_time  DateTime,
    ingested_at DateTime DEFAULT now()
)
ENGINE = MergeTree()
PARTITION BY toYYYYMM(event_time)
ORDER BY (event_time, order_id)
TTL
    event_time + INTERVAL 30 DAY  TO VOLUME 'warm',
    event_time + INTERVAL 30 DAY  RECOMPRESS CODEC(ZSTD(3)),
    event_time + INTERVAL 180 DAY TO VOLUME 'cold',
    event_time + INTERVAL 180 DAY RECOMPRESS CODEC(ZSTD(9))
SETTINGS storage_policy = 'hot_warm_cold';

INSERT INTO bronze.raw_orders (order_id, customer_id, category, amount, status, event_time) VALUES
('ORD-001', 'CUST-01', 'Electronics', 15000000, 'PAID',      now() - INTERVAL 2 DAY),
('ORD-001', 'CUST-01', 'Electronics', 15000000, 'PAID',      now() - INTERVAL 2 DAY),
('ORD-002', 'CUST-02', 'Fashion',     -500000,  'PAID',      now() - INTERVAL 1 DAY),
('ORD-003', 'CUST-03', 'Books',       350000,   'PAID',      now()),
('ORD-004', 'CUST-01', 'Electronics', 8200000,  'PAID',      now() - INTERVAL 60 DAY),
('ORD-005', 'CUST-04', 'Home',        1200000,  'CANCELLED', now() - INTERVAL 65 DAY),
('ORD-006', 'CUST-02', 'Fashion',     950000,   'PAID',      now() - INTERVAL 250 DAY),
('ORD-007', 'CUST-05', 'Electronics', 22000000, 'PAID',      now() - INTERVAL 260 DAY);

ALTER TABLE bronze.raw_orders MATERIALIZE TTL SETTINGS mutations_sync = 1;
OPTIMIZE TABLE bronze.raw_orders FINAL;

CREATE TABLE silver.clean_orders
(
    order_id    String,
    customer_id String,
    category    LowCardinality(String),
    amount      Float64,
    event_time  DateTime
)
ENGINE = MergeTree()
PARTITION BY toYYYYMM(event_time)
ORDER BY (category, event_time, order_id)
TTL
    event_time + INTERVAL 90 DAY  TO VOLUME 'warm',
    event_time + INTERVAL 365 DAY TO VOLUME 'cold'
SETTINGS storage_policy = 'hot_warm_cold';

INSERT INTO silver.clean_orders
SELECT DISTINCT
    order_id,
    customer_id,
    upper(trim(category)) AS category,
    amount,
    event_time
FROM bronze.raw_orders
WHERE amount > 0 AND status = 'PAID';

CREATE TABLE gold.revenue_by_category
(
    report_month    UInt32,
    category        LowCardinality(String),
    order_count     UInt64,
    total_revenue   Float64,
    avg_order_value Float64
)
ENGINE = MergeTree()
ORDER BY (report_month, category)
SETTINGS storage_policy = 'hot_warm_cold';

INSERT INTO gold.revenue_by_category
SELECT
    toYYYYMM(event_time)  AS report_month,
    category,
    count()               AS order_count,
    sum(amount)           AS total_revenue,
    round(avg(amount), 0) AS avg_order_value
FROM silver.clean_orders
GROUP BY report_month, category;