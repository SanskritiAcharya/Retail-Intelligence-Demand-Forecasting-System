-- ==========================================
-- Advanced SQL Analytics
-- ==========================================

-- 1. Monthly Revenue
-- Insight: Tracks overall business growth and seasonality. Understands peaks in income.
SELECT 
    d.year,
    d.month,
    SUM(f.net_amount) AS total_revenue,
    SUM(f.quantity) AS total_items_sold
FROM Fact_Sales f
JOIN Dim_Date d ON f.date_id = d.date_id
GROUP BY d.year, d.month
ORDER BY d.year, d.month;

-- 2. Category & Store Performance
-- Insight: Identifies top-performing product categories across different physical or digital storefronts.
SELECT 
    p.product_category,
    s.store_location,
    SUM(f.net_amount) AS total_revenue,
    COUNT(f.transaction_id) AS total_transactions
FROM Fact_Sales f
JOIN Dim_Product p ON f.product_sk = p.product_sk
JOIN Dim_Store s ON f.store_sk = s.store_sk
GROUP BY p.product_category, s.store_location
ORDER BY total_revenue DESC;

-- 3. Online vs Offline Sales
-- Insight: Compares brick-and-mortar vs digital sales channels to allocate future strategic investments.
SELECT 
    CASE WHEN s.store_location = 'Online' THEN 'Online' ELSE 'Offline' END AS channel_type,
    SUM(f.net_amount) AS total_revenue,
    COUNT(f.transaction_id) AS total_transactions
FROM Fact_Sales f
JOIN Dim_Store s ON f.store_sk = s.store_sk
GROUP BY 
    CASE WHEN s.store_location = 'Online' THEN 'Online' ELSE 'Offline' END
ORDER BY total_revenue DESC;

-- 4. RFM Analysis (Recency, Frequency, Monetary)
-- Insight: Segments customers based on purchasing behavior for targeted marketing campaigns.
WITH CustomerAgg AS (
    SELECT 
        c.customer_id,
        MAX(d.date) AS last_purchase_date,
        COUNT(DISTINCT f.transaction_id) AS frequency,
        SUM(f.net_amount) AS monetary_value
    FROM Fact_Sales f
    JOIN Dim_Customer c ON f.customer_sk = c.customer_sk
    JOIN Dim_Date d ON f.date_id = d.date_id
    GROUP BY c.customer_id
),
RFM_Calc AS (
    SELECT 
        customer_id,
        CURRENT_DATE - last_purchase_date AS recency_days,
        frequency,
        monetary_value,
        NTILE(4) OVER (ORDER BY CURRENT_DATE - last_purchase_date DESC) AS R_Score,
        NTILE(4) OVER (ORDER BY frequency ASC) AS F_Score,
        NTILE(4) OVER (ORDER BY monetary_value ASC) AS M_Score
    FROM CustomerAgg
)
SELECT 
    customer_id,
    recency_days,
    frequency,
    monetary_value,
    R_Score, F_Score, M_Score,
    (R_Score * 100 + F_Score * 10 + M_Score) AS RFM_Score
FROM RFM_Calc
ORDER BY RFM_Score DESC;

-- 5. Customer Lifetime Value (CLV)
-- Insight: Estimates the total continuous value a customer brings over their entire lifecycle.
SELECT 
    c.customer_id,
    c.full_name,
    MIN(d.date) AS first_purchase_date,
    MAX(d.date) AS last_purchase_date,
    COUNT(DISTINCT f.transaction_id) AS total_orders,
    SUM(f.net_amount) AS total_lifetime_value,
    (SUM(f.net_amount) / NULLIF(COUNT(DISTINCT f.transaction_id), 0)) AS avg_order_value
FROM Fact_Sales f
JOIN Dim_Customer c ON f.customer_sk = c.customer_sk
JOIN Dim_Date d ON f.date_id = d.date_id
GROUP BY c.customer_id, c.full_name
ORDER BY total_lifetime_value DESC
LIMIT 100;

-- 6. Campaign ROI Validation
-- Insight: Validates which marketing campaigns yield the highest genuine Return on Investment based on correlated sales.
SELECT 
    c.campaign_name,
    c.campaign_type,
    p.budget,
    p.conversions,
    p.roi AS reported_roi,
    -- Actual revenue attributed roughly via timeline intersection
    COALESCE(SUM(f.net_amount), 0) AS segment_revenue,
    ((COALESCE(SUM(f.net_amount), 0) - p.budget) / NULLIF(p.budget, 0)) * 100 AS calculated_actual_roi
FROM Fact_CampaignPerformance p
JOIN Dim_Campaign c ON p.campaign_sk = c.campaign_sk
LEFT JOIN Fact_Sales f ON f.date_id >= CAST(TO_CHAR(c.start_date, 'YYYYMMDD') AS INT) 
                       AND f.date_id <= CAST(TO_CHAR(c.end_date, 'YYYYMMDD') AS INT)
GROUP BY c.campaign_name, c.campaign_type, p.budget, p.conversions, p.roi
ORDER BY calculated_actual_roi DESC;

-- 7. Support Impact on Repeat Purchases
-- Insight: Analyzes if slow technical/customer support resolution times negatively impact future customer retention.
WITH SupportResolution AS (
    SELECT 
        customer_sk,
        AVG(resolution_days) AS avg_resolution_days,
        COUNT(ticket_id) AS total_tickets
    FROM Fact_Support
    GROUP BY customer_sk
),
CustomerSales AS (
    SELECT 
        customer_sk,
        COUNT(transaction_id) AS total_purchases
    FROM Fact_Sales
    GROUP BY customer_sk
)
SELECT 
    CASE 
        WHEN sr.avg_resolution_days <= 1 THEN 'Fast (<1 day)'
        WHEN sr.avg_resolution_days <= 3 THEN 'Medium (1-3 days)'
        ELSE 'Slow (>3 days)'
    END AS resolution_speed_bucket,
    COUNT(sr.customer_sk) AS customers_in_bucket,
    AVG(COALESCE(cs.total_purchases, 0)) AS avg_repeat_purchases
FROM SupportResolution sr
LEFT JOIN CustomerSales cs ON sr.customer_sk = cs.customer_sk
GROUP BY 
    CASE 
        WHEN sr.avg_resolution_days <= 1 THEN 'Fast (<1 day)'
        WHEN sr.avg_resolution_days <= 3 THEN 'Medium (1-3 days)'
        ELSE 'Slow (>3 days)'
    END
ORDER BY avg_repeat_purchases DESC;
