-- ==========================================
-- SQL Data Warehouse Schema (Star Schema)
-- Target Dialect: PostgreSQL (compatible with most standard SQL DBs)
-- ==========================================

-- ==========================================
-- 1. STAGING TABLES
-- ==========================================
CREATE TABLE stg_customers (
    customer_id VARCHAR(255),
    full_name VARCHAR(255),
    age FLOAT,
    gender VARCHAR(50),
    email VARCHAR(255),
    phone VARCHAR(50),
    street_address VARCHAR(255),
    city VARCHAR(100),
    state VARCHAR(100),
    zip_code VARCHAR(20),
    registration_date DATE,
    preferred_channel VARCHAR(50)
);

CREATE TABLE stg_transactions (
    transaction_id VARCHAR(255),
    customer_id VARCHAR(255),
    quantity FLOAT,
    price FLOAT,
    transaction_date TIMESTAMP,
    store_location VARCHAR(255),
    payment_method VARCHAR(50),
    discount_applied FLOAT,
    total_amount FLOAT,
    net_amount FLOAT,
    year INT,
    month INT,
    product_id VARCHAR(50)
);

CREATE TABLE stg_interactions (
    interaction_id VARCHAR(255),
    customer_id VARCHAR(255),
    channel VARCHAR(50),
    interaction_type VARCHAR(50),
    interaction_date TIMESTAMP,
    duration FLOAT,
    page_or_product VARCHAR(255),
    session_id VARCHAR(255)
);

CREATE TABLE stg_campaigns (
    campaign_id VARCHAR(255),
    campaign_name VARCHAR(255),
    campaign_type VARCHAR(100),
    start_date DATE,
    end_date DATE,
    target_segment VARCHAR(255),
    budget FLOAT,
    impressions FLOAT,
    clicks FLOAT,
    conversions FLOAT,
    conversion_rate FLOAT,
    roi FLOAT
);

CREATE TABLE stg_reviews (
    review_id VARCHAR(255),
    customer_id VARCHAR(255),
    transaction_date DATE,
    review_date DATE,
    rating INT,
    review_title VARCHAR(255),
    review_text TEXT,
    product_id VARCHAR(50)
);

CREATE TABLE stg_support (
    ticket_id VARCHAR(255),
    customer_id VARCHAR(255),
    issue_category VARCHAR(100),
    priority VARCHAR(50),
    submission_date TIMESTAMP,
    resolution_date TIMESTAMP,
    resolution_status VARCHAR(50),
    resolution_time_hours FLOAT,
    customer_satisfaction_score FLOAT,
    notes TEXT,
    resolution_days FLOAT
);

-- Auxiliary staging for dimension pre-generation (from python scripts)
CREATE TABLE stg_dim_product (
    product_id VARCHAR(50),
    product_name VARCHAR(255),
    product_category VARCHAR(100)
);

CREATE TABLE stg_dim_date (
    date_id INT,
    date DATE,
    year INT,
    quarter INT,
    month INT,
    day INT,
    day_of_week INT,
    is_weekend BOOLEAN
);

-- ==========================================
-- 2. DIMENSION TABLES
-- ==========================================

CREATE TABLE Dim_Customer (
    customer_sk SERIAL PRIMARY KEY, -- Surrogate Key
    customer_id VARCHAR(255) UNIQUE,     -- Business Key
    full_name VARCHAR(255),
    age FLOAT,
    gender VARCHAR(50),
    city VARCHAR(100),
    state VARCHAR(100),
    preferred_channel VARCHAR(50),
    registration_date DATE
);

CREATE TABLE Dim_Product (
    product_sk SERIAL PRIMARY KEY,
    product_id VARCHAR(50) UNIQUE,
    product_name VARCHAR(255),
    product_category VARCHAR(100)
);

CREATE TABLE Dim_Date (
    date_id INT PRIMARY KEY,
    date DATE,
    year INT,
    quarter INT,
    month INT,
    day INT,
    day_of_week INT,
    is_weekend BOOLEAN
);

CREATE TABLE Dim_Store (
    store_sk SERIAL PRIMARY KEY,
    store_location VARCHAR(255) UNIQUE
);

CREATE TABLE Dim_Channel (
    channel_sk SERIAL PRIMARY KEY,
    channel_name VARCHAR(50) UNIQUE
);

CREATE TABLE Dim_Campaign (
    campaign_sk SERIAL PRIMARY KEY,
    campaign_id VARCHAR(255) UNIQUE,
    campaign_name VARCHAR(255),
    campaign_type VARCHAR(100),
    target_segment VARCHAR(255),
    start_date DATE,
    end_date DATE
);

-- ==========================================
-- 3. FACT TABLES
-- ==========================================

CREATE TABLE Fact_Sales (
    sales_id SERIAL PRIMARY KEY,
    transaction_id VARCHAR(255) UNIQUE,
    customer_sk INT REFERENCES Dim_Customer(customer_sk),
    product_sk INT REFERENCES Dim_Product(product_sk),
    date_id INT REFERENCES Dim_Date(date_id),
    store_sk INT REFERENCES Dim_Store(store_sk),
    quantity FLOAT,
    price FLOAT,
    discount_applied FLOAT,
    total_amount FLOAT,
    net_amount FLOAT,
    payment_method VARCHAR(50)
);
CREATE INDEX idx_fact_sales_customer ON Fact_Sales(customer_sk);
CREATE INDEX idx_fact_sales_date ON Fact_Sales(date_id);

CREATE TABLE Fact_Interactions (
    interaction_sk SERIAL PRIMARY KEY,
    interaction_id VARCHAR(255) UNIQUE,
    customer_sk INT REFERENCES Dim_Customer(customer_sk),
    channel_sk INT REFERENCES Dim_Channel(channel_sk),
    date_id INT REFERENCES Dim_Date(date_id),
    interaction_type VARCHAR(50),
    duration FLOAT,
    page_or_product VARCHAR(255),
    session_id VARCHAR(255)
);
CREATE INDEX idx_fact_int_customer ON Fact_Interactions(customer_sk);
CREATE INDEX idx_fact_int_date ON Fact_Interactions(date_id);

CREATE TABLE Fact_Support (
    support_sk SERIAL PRIMARY KEY,
    ticket_id VARCHAR(255) UNIQUE,
    customer_sk INT REFERENCES Dim_Customer(customer_sk),
    submission_date_id INT REFERENCES Dim_Date(date_id),
    resolution_date_id INT REFERENCES Dim_Date(date_id),
    issue_category VARCHAR(100),
    priority VARCHAR(50),
    resolution_status VARCHAR(50),
    resolution_time_hours FLOAT,
    resolution_days FLOAT,
    customer_satisfaction_score FLOAT
);
CREATE INDEX idx_fact_sup_customer ON Fact_Support(customer_sk);
CREATE INDEX idx_fact_sup_sub_date ON Fact_Support(submission_date_id);

CREATE TABLE Fact_CampaignPerformance (
    performance_sk SERIAL PRIMARY KEY,
    campaign_sk INT REFERENCES Dim_Campaign(campaign_sk),
    budget FLOAT,
    impressions FLOAT,
    clicks FLOAT,
    conversions FLOAT,
    conversion_rate FLOAT,
    roi FLOAT
);
