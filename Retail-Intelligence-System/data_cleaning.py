import pandas as pd
import numpy as np
import os

# Define paths
DATA_DIR = r"c:\sanskriti\retail_data"
OUTPUT_DIR = os.path.join(DATA_DIR, "Retail-Intelligence-System", "cleaned_data")
os.makedirs(OUTPUT_DIR, exist_ok=True)

print("Starting Data Cleaning Process...")

# 1. Load Datasets
print("Loading datasets...")
try:
    customers = pd.read_csv(os.path.join(DATA_DIR, "customers.csv"))
    transactions = pd.read_csv(os.path.join(DATA_DIR, "transactions.csv"))
    interactions = pd.read_csv(os.path.join(DATA_DIR, "interactions.csv"))
    campaigns = pd.read_csv(os.path.join(DATA_DIR, "campaigns.csv"))
    reviews = pd.read_csv(os.path.join(DATA_DIR, "customer_reviews_complete.csv"))
    support = pd.read_csv(os.path.join(DATA_DIR, "support_tickets.csv"))
except Exception as e:
    print(f"Error loading datasets: {e}")
    exit(1)

# 2. Handle missing values & standardize fields
print("Cleaning Customers...")
customers['gender'] = customers['gender'].fillna('Unknown').str.title()
customers['preferred_channel'] = customers['preferred_channel'].fillna('Unknown').str.lower()
customers['registration_date'] = pd.to_datetime(customers['registration_date'], errors='coerce')

print("Cleaning Transactions...")
# Derived columns
transactions['transaction_date'] = pd.to_datetime(transactions['transaction_date'], errors='coerce')
transactions['discount_applied'] = transactions['discount_applied'].fillna(0)
transactions['total_amount'] = transactions['price'] * transactions['quantity']
transactions['net_amount'] = transactions['total_amount'] - transactions['discount_applied']
transactions['year'] = transactions['transaction_date'].dt.year
transactions['month'] = transactions['transaction_date'].dt.month
transactions['store_location'] = transactions['store_location'].fillna('Unknown').str.strip().str.title()

print("Cleaning Interactions...")
interactions['interaction_date'] = pd.to_datetime(interactions['interaction_date'], errors='coerce')
interactions['channel'] = interactions['channel'].fillna('unknown').str.lower()
interactions['duration'] = interactions['duration'].fillna(0)

print("Cleaning Campaigns...")
campaigns['start_date'] = pd.to_datetime(campaigns['start_date'], errors='coerce')
campaigns['end_date'] = pd.to_datetime(campaigns['end_date'], errors='coerce')
campaigns['budget'] = campaigns['budget'].fillna(0)

print("Cleaning Reviews...")
reviews['transaction_date'] = pd.to_datetime(reviews['transaction_date'], errors='coerce')
reviews['review_date'] = pd.to_datetime(reviews['review_date'], errors='coerce')

print("Cleaning Support Tickets...")
support['submission_date'] = pd.to_datetime(support['submission_date'], errors='coerce')
support['resolution_date'] = pd.to_datetime(support['resolution_date'], errors='coerce')
support['resolution_days'] = (support['resolution_date'] - support['submission_date']).dt.total_seconds() / (24*3600)
support['priority'] = support['priority'].fillna('Medium').str.title()

# 3. Generate Product Dimension
print("Generating Dim_Product...")
dim_product = transactions[['product_name', 'product_category']].drop_duplicates().reset_index(drop=True)
# Ensure no null product names if any
dim_product = dim_product.dropna(subset=['product_name'])
dim_product['product_id'] = ['PROD_' + str(i).zfill(4) for i in range(1, len(dim_product) + 1)]
dim_product = dim_product[['product_id', 'product_name', 'product_category']]

# 4. Generate Date Dimension
print("Generating Dim_Date...")
all_dates = pd.concat([
    customers['registration_date'],
    transactions['transaction_date'],
    interactions['interaction_date'],
    campaigns['start_date'],
    campaigns['end_date'],
    reviews['review_date'],
    support['submission_date']
]).dropna().dt.normalize().drop_duplicates().sort_values()

dim_date = pd.DataFrame({'date': all_dates})
dim_date['date_id'] = dim_date['date'].dt.strftime('%Y%m%d').astype(int)
dim_date['year'] = dim_date['date'].dt.year
dim_date['quarter'] = dim_date['date'].dt.quarter
dim_date['month'] = dim_date['date'].dt.month
dim_date['day'] = dim_date['date'].dt.day
dim_date['day_of_week'] = dim_date['date'].dt.dayofweek
dim_date['is_weekend'] = dim_date['day_of_week'].isin([5, 6])
dim_date = dim_date[['date_id', 'date', 'year', 'quarter', 'month', 'day', 'day_of_week', 'is_weekend']]

# Map product_id back to transactions and reviews
print("Mapping Product ID to Transactions and Reviews...")
transactions = transactions.merge(dim_product, on=['product_name', 'product_category'], how='left')
reviews = reviews.merge(dim_product, on=['product_name', 'product_category'], how='left')

# Drop original product_name and product_category as we have surrogate product_id now
transactions.drop(['product_name', 'product_category'], axis=1, inplace=True)
reviews.drop(['product_name', 'product_category'], axis=1, inplace=True)

print("Exporting Cleaned Datasets...")
customers.to_csv(os.path.join(OUTPUT_DIR, "cleaned_customers.csv"), index=False)
transactions.to_csv(os.path.join(OUTPUT_DIR, "cleaned_transactions.csv"), index=False)
interactions.to_csv(os.path.join(OUTPUT_DIR, "cleaned_interactions.csv"), index=False)
campaigns.to_csv(os.path.join(OUTPUT_DIR, "cleaned_campaigns.csv"), index=False)
reviews.to_csv(os.path.join(OUTPUT_DIR, "cleaned_reviews.csv"), index=False)
support.to_csv(os.path.join(OUTPUT_DIR, "cleaned_support_tickets.csv"), index=False)

dim_product.to_csv(os.path.join(OUTPUT_DIR, "dim_product.csv"), index=False)
dim_date.to_csv(os.path.join(OUTPUT_DIR, "dim_date.csv"), index=False)

print("Data cleaning and prep complete!")
