# Entity-Relationship (ER) Diagram Explanation: Star Schema

The Data Warehouse for the Retail Intelligence system is designed using a **Star Schema** architecture tailored for Online Analytical Processing (OLAP). This structure optimizes query performance for complex aggregations and business intelligence dashboards.

## Core Architecture

### Dimensions (The "Who, What, Where, When, How")
Dimension tables contain descriptive attributes that we slice and dice the fact data by.

1. **`Dim_Customer`**: 
   - **Grain**: One row per unique customer.
   - **Attributes**: Demographics (Age, Gender), Location (City, State), Preferences.
   - **Key**: `customer_sk` (Surrogate Key) linked to `customer_id` (Business Key).

2. **`Dim_Product`**: 
   - **Grain**: One row per unique physical or digital product.
   - **Attributes**: Product Name, Category.

3. **`Dim_Date`**: 
   - **Grain**: One row per calendar day.
   - **Attributes**: Year, Quarter, Month, Day, Day of Week, Is Weekend flag.
   - **Note**: Replaces standard timestamp grouping overhead and allows filtering by holidays/weekends.

4. **`Dim_Store`**: 
   - **Grain**: One row per retail location or abstract concept (e.g., 'Online').

5. **`Dim_Channel`**: 
   - **Grain**: One row per interaction medium (e.g., 'web', 'mobile app', 'in-store').

6. **`Dim_Campaign`**: 
   - **Grain**: One row per marketing initiative.
   - **Attributes**: Campaign Type, Target Segment, Dates.

### Fact Tables (The "Events")
Fact tables contain the measurable, quantitative data about a business event. They sit at the center of the "Star" and consist entirely of surrogate foreign keys and numeric measures.

1. **`Fact_Sales` (Core Transaction Fact)**:
   - **Grain**: One row per distinct purchased item.
   - **Foreign Keys**: `customer_sk`, `product_sk`, `date_id`, `store_sk`.
   - **Measures**: `quantity`, `price`, `discount_applied`, `total_amount`, `net_amount`.

2. **`Fact_Interactions` (Digital Engagement Fact)**:
   - **Grain**: One row per user interaction (e.g., page view, click, wishlist add).
   - **Foreign Keys**: `customer_sk`, `channel_sk`, `date_id`.
   - **Measures**: `duration` (in seconds).

3. **`Fact_Support` (Customer Service Fact)**:
   - **Grain**: One row per support ticket.
   - **Foreign Keys**: `customer_sk`, `submission_date_id`, `resolution_date_id`.
   - **Measures**: `resolution_time_hours`, `resolution_days`, `customer_satisfaction_score`.

4. **`Fact_CampaignPerformance` (Aggregate Fact via Snapshot)**:
   - **Grain**: One row per marketing campaign summary.
   - **Foreign Keys**: `campaign_sk`.
   - **Measures**: `budget`, `impressions`, `clicks`, `conversions`, `conversion_rate`, `roi`.

## Design Decisions
- **Surrogate Keys**: We utilized auto-incrementing integers (`SERIAL` in PostgreSQL / `IDENTITY` in SQL Server) for all Dimension Primary Keys (e.g., `customer_sk`). This isolates the Data Warehouse from upstream changes in the operational source systems (Business Keys like GUIDs).
- **Default/Unknown Members**: During ETL, `LEFT JOIN`s are paired with `COALESCE(sk, -1)` to ensure referential integrity for Early Arriving Facts (e.g., a transaction occurs for a customer not yet in the dimension table).
- **Date Dimension IDs**: Using integer formats like `YYYYMMDD` (e.g., 20240105) for `date_id` speeds up partitioned indexing and range scans considerably compared to indexing a standard `DATE` type.
