import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import seaborn as sns
from statsmodels.tsa.arima.model import ARIMA
from sklearn.metrics import mean_absolute_error, mean_squared_error
import os
import warnings
warnings.filterwarnings('ignore')

DATA_DIR = r"c:\sanskriti\retail_data\Retail-Intelligence-System\cleaned_data"
OUTPUT_DIR = r"c:\sanskriti\retail_data\Retail-Intelligence-System"

print("Loading cleaned transactions...")
df = pd.read_csv(os.path.join(DATA_DIR, "cleaned_transactions.csv"))
df['transaction_date'] = pd.to_datetime(df['transaction_date'])

# 1. Monthly Aggregation
print("Aggregating sales by month...")
monthly_sales = df.set_index('transaction_date').resample('ME')['net_amount'].sum().reset_index()
monthly_sales.columns = ['Date', 'Revenue']
monthly_sales = monthly_sales.sort_values('Date').dropna()

# If not enough data, warn the user
if len(monthly_sales) < 12:
    print("Warning: Less than 12 months of data available. Forecast might not be highly reliable.")

# 2. Train-Test Split (Last 3 months as test)
test_size = min(3, max(1, len(monthly_sales) // 5))
train = monthly_sales.iloc[:-test_size]
test = monthly_sales.iloc[-test_size:]

print(f"Training on {len(train)} months, Testing on {len(test)} months.")

# 3. Fit ARIMA Model
# Using an order of (p,d,q) = (1,1,1) as a baseline for trend data
history = train['Revenue'].values
predictions = list()

print("Evaluating ARIMA(1,1,1) model...")
for t in range(len(test)):
    model = ARIMA(history, order=(1,1,1))
    model_fit = model.fit()
    yhat = model_fit.forecast()[0]
    predictions.append(yhat)
    # append actual test value to history for the next step prediction
    history = np.append(history, test['Revenue'].iloc[t])

# 4. MAE & RMSE
if len(test) > 0:
    mae = mean_absolute_error(test['Revenue'], predictions)
    rmse = np.sqrt(mean_squared_error(test['Revenue'], predictions))
    print(f"Model Evaluation -> MAE: ${mae:,.2f} | RMSE: ${rmse:,.2f}")
else:
    print("Not enough data to run an evaluation split.")

# 5. 6-Month Future Forecast
print("Predicting the next 6 months...")
final_model = ARIMA(monthly_sales['Revenue'], order=(1,1,1))
final_fit = final_model.fit()
forecast_6m = final_fit.forecast(steps=6)

future_dates = pd.date_range(start=monthly_sales['Date'].iloc[-1] + pd.Timedelta(days=1), periods=6, freq='ME')
forecast_df = pd.DataFrame({'Date': future_dates, 'Forecast_Revenue': forecast_6m.values})

# 6. Visualization
plt.figure(figsize=(12, 6))
plt.plot(monthly_sales['Date'], monthly_sales['Revenue'], label='Actual Revenue', marker='o', color='blue')

if len(test) > 0:
    plt.plot(test['Date'], predictions, label='Test Predictions', marker='x', color='orange', linestyle='--')

plt.plot(forecast_df['Date'], forecast_df['Forecast_Revenue'], label='6-Month Forecast', marker='s', color='green', linestyle='--')

plt.title('Monthly Sales Revenue: Actuals vs Forecast (ARIMA)')
plt.xlabel('Date')
plt.ylabel('Revenue ($)')
plt.legend()
plt.grid(True)
plt.tight_layout()

# Save plot
plot_path = os.path.join(OUTPUT_DIR, "revenue_forecast.png")
plt.savefig(plot_path)
print(f"Forecast plot saved to: {plot_path}")

# Display forecast results
print("\n--- 6 Month Revenue Forecast ---")
print(forecast_df.to_string(index=False))
