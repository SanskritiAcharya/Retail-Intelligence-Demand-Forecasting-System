-- ==========================================
-- ETL Process: Staging to Data Warehouse
-- ==========================================

-- 1. LOAD DIMENSION TABLES

-- Dim_Customer
INSERT INTO Dim_Customer (customer_id, full_name, age, gender, city, state, preferred_channel, registration_date)
SELECT DISTINCT 
    customer_id, full_name, age, gender, city, state, preferred_channel, registration_date
FROM stg_customers
ON CONFLICT (customer_id) DO NOTHING;

-- Dim_Product
INSERT INTO Dim_Product (product_id, product_name, product_category)
SELECT DISTINCT product_id, product_name, product_category 
FROM stg_dim_product
ON CONFLICT (product_id) DO NOTHING;

-- Dim_Date
INSERT INTO Dim_Date (date_id, date, year, quarter, month, day, day_of_week, is_weekend)
SELECT date_id, date, year, quarter, month, day, day_of_week, is_weekend
FROM stg_dim_date
ON CONFLICT (date_id) DO NOTHING;

-- Dim_Store
INSERT INTO Dim_Store (store_location)
SELECT DISTINCT store_location 
FROM stg_transactions
WHERE store_location IS NOT NULL
ON CONFLICT (store_location) DO NOTHING;

-- Dim_Channel
INSERT INTO Dim_Channel (channel_name)
SELECT DISTINCT channel 
FROM stg_interactions
WHERE channel IS NOT NULL
ON CONFLICT (channel_name) DO NOTHING;

-- Dim_Campaign
INSERT INTO Dim_Campaign (campaign_id, campaign_name, campaign_type, target_segment, start_date, end_date)
SELECT DISTINCT campaign_id, campaign_name, campaign_type, target_segment, start_date, end_date
FROM stg_campaigns
ON CONFLICT (campaign_id) DO NOTHING;

-- ==========================================
-- 2. LOAD FACT TABLES
-- ==========================================

-- Fact_Sales
INSERT INTO Fact_Sales (
    transaction_id, customer_sk, product_sk, date_id, store_sk, 
    quantity, price, discount_applied, total_amount, net_amount, payment_method
)
SELECT 
    t.transaction_id,
    COALESCE(c.customer_sk, -1),
    COALESCE(p.product_sk, -1),
    CAST(TO_CHAR(t.transaction_date, 'YYYYMMDD') AS INT) AS date_id,
    COALESCE(s.store_sk, -1),
    t.quantity,
    t.price,
    t.discount_applied,
    t.total_amount,
    t.net_amount,
    t.payment_method
FROM stg_transactions t
LEFT JOIN Dim_Customer c ON t.customer_id = c.customer_id
LEFT JOIN Dim_Product p ON t.product_id = p.product_id
LEFT JOIN Dim_Store s ON t.store_location = s.store_location
ON CONFLICT (transaction_id) DO NOTHING;

-- Fact_Interactions
INSERT INTO Fact_Interactions (
    interaction_id, customer_sk, channel_sk, date_id, 
    interaction_type, duration, page_or_product, session_id
)
SELECT 
    i.interaction_id,
    COALESCE(c.customer_sk, -1),
    COALESCE(ch.channel_sk, -1),
    CAST(TO_CHAR(i.interaction_date, 'YYYYMMDD') AS INT) AS date_id,
    i.interaction_type,
    i.duration,
    i.page_or_product,
    i.session_id
FROM stg_interactions i
LEFT JOIN Dim_Customer c ON i.customer_id = c.customer_id
LEFT JOIN Dim_Channel ch ON i.channel = ch.channel_name
ON CONFLICT (interaction_id) DO NOTHING;

-- Fact_Support
INSERT INTO Fact_Support (
    ticket_id, customer_sk, submission_date_id, resolution_date_id, 
    issue_category, priority, resolution_status, resolution_time_hours, 
    resolution_days, customer_satisfaction_score
)
SELECT 
    sup.ticket_id,
    COALESCE(c.customer_sk, -1),
    CAST(TO_CHAR(sup.submission_date, 'YYYYMMDD') AS INT) AS submission_date_id,
    CAST(TO_CHAR(sup.resolution_date, 'YYYYMMDD') AS INT) AS resolution_date_id,
    sup.issue_category,
    sup.priority,
    sup.resolution_status,
    sup.resolution_time_hours,
    sup.resolution_days,
    sup.customer_satisfaction_score
FROM stg_support sup
LEFT JOIN Dim_Customer c ON sup.customer_id = c.customer_id
ON CONFLICT (ticket_id) DO NOTHING;

-- Fact_CampaignPerformance
INSERT INTO Fact_CampaignPerformance (
    campaign_sk, budget, impressions, clicks, conversions, conversion_rate, roi
)
SELECT 
    camp.campaign_sk,
    stg.budget,
    stg.impressions,
    stg.clicks,
    stg.conversions,
    stg.conversion_rate,
    stg.roi
FROM stg_campaigns stg
JOIN Dim_Campaign camp ON stg.campaign_id = camp.campaign_id;
