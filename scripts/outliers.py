import sys
from pathlib import Path
import numpy as np
import pandas as pd
from sklearn.ensemble import IsolationForest

PROC = Path(sys.argv[1] if len(sys.argv) > 1 else "data/processed")

orders = pd.read_csv(PROC / "cleaned_orders.csv")
inventory = pd.read_csv(PROC / "cleaned_inventory.csv")
shipment = pd.read_csv(PROC / "cleaned_shipment.csv")
risk = pd.read_csv(PROC / "cleaned_risk_events.csv")
products = pd.read_csv(PROC / "cleaned_products.csv")

# (table, column) pairs the PDF asks about, plus product price
TARGETS = {
    "orders.final_amount": orders["final_amount"],
    "inventory.available_stock": inventory["available_stock"],
    "shipment.delivery_days": shipment["delivery_days"].dropna(),
    "risk_events.estimated_loss": risk["estimated_loss"],
    "products.selling_price": products["selling_price"],
}

def iqr_flags(s):
    q1, q3 = s.quantile([0.25, 0.75])
    fence = 1.5 * (q3 - q1)
    return (s < q1 - fence) | (s > q3 + fence)

def z_flags(s, k=3):
    return ((s - s.mean()) / s.std()).abs() > k

def iso_flags(s, contamination=0.05):
    model = IsolationForest(contamination=contamination, random_state=42)
    return pd.Series(model.fit_predict(s.to_frame()) == -1, index=s.index)

rows = []
for name, s in TARGETS.items():
    s = s.astype(float)
    f = {"IQR": iqr_flags(s), "Z-score": z_flags(s), "Isolation Forest": iso_flags(s)}
    both = f["IQR"] & f["Z-score"]
    rows.append({
        "column": name,
        "IQR": int(f["IQR"].sum()),
        "Z-score": int(f["Z-score"].sum()),
        "Isolation Forest": int(f["Isolation Forest"].sum()),
        "IQR and Z-score": int(both.sum()),
        "all three": int((both & f["Isolation Forest"]).sum()),
    })
out = pd.DataFrame(rows)
print(out.to_string(index=False))

# Question 63: how much do the methods agree on the loss column?
s = risk["estimated_loss"].astype(float)
iqr, z, iso = iqr_flags(s), z_flags(s), iso_flags(s)
print("\nZ-score outliers also found by IQR:", f"{(z & iqr).sum() / z.sum():.0%}")
print("IQR outliers also found by Z-score:", f"{(z & iqr).sum() / iqr.sum():.0%}")

# Correlation (PDF step 23): numeric columns of orders
print("\nCorrelation, orders:")
print(orders[["subtotal", "discount_amount", "tax_amount", "shipping_amount", "final_amount"]].corr().round(2))
