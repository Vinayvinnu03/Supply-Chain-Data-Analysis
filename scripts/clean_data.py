import sys
from pathlib import Path
import numpy as np
import pandas as pd

RAW = Path(sys.argv[1] if len(sys.argv) > 1 else "data/raw")
OUT = Path(sys.argv[2] if len(sys.argv) > 2 else "data/processed")
OUT.mkdir(parents=True, exist_ok=True)

NAMES = ["categories", "customers", "suppliers", "warehouses", "products",
         "inventory", "orders", "order_items", "shipment", "risk_events",
         "shipping_risk"]
DATE_COLS = {
    "customers": ["date_of_birth", "registration_date"],
    "products": ["launch_date"],
    "inventory": ["last_restock_update"],
    "orders": ["order_date", "expected_delivery_date"],
    "shipment": ["shipped_date", "expected_delivery_date", "actual_delivery_date"],
    "risk_events": ["event_date", "resolved_date"],
}

# 1. Load, standardise column names, strip stray spaces in text columns
t = {}
for n in NAMES:
    df = pd.read_csv(RAW / f"{n}.csv")
    df.columns = df.columns.str.strip().str.lower().str.replace(" ", "_")
    for c in df.select_dtypes(include=["object", "string"]).columns:
        df[c] = df[c].str.strip()
    t[n] = df

# 2. Dates are text in dd-mm-yyyy: convert explicitly (never let pandas guess)
for n, cols in DATE_COLS.items():
    for c in cols:
        t[n][c] = pd.to_datetime(t[n][c], format="%d-%m-%Y", errors="coerce")

# 3. Feature engineering (all columns exist in your files)
o = t["orders"]
o["order_year"] = o["order_date"].dt.year
o["order_month"] = o["order_date"].dt.month
o["order_ym"] = o["order_date"].dt.strftime("%Y-%m")
o["is_cancelled_or_returned"] = o["order_status"].isin(["Cancelled", "Returned"])

oi = t["order_items"]
# line_total does NOT follow price (see guide), so build a price-based measure
oi["net_item_sales"] = (oi["quantity"] * oi["unit_price"]
                        * (1 - oi["discount_percent"] / 100)).round(2)

s = t["shipment"]
s["is_late"] = np.where(s["is_on_time"] == "No", 1,
                        np.where(s["is_on_time"] == "Yes", 0, np.nan))  # Pending = NaN

c = t["customers"]
c["flag_under18_at_reg"] = c["registration_date"] < (c["date_of_birth"] + pd.DateOffset(years=18))
c["flag_short_postal"] = c["postal_code"] < 100000

p = t["products"]
inv = t["inventory"].merge(p[["product_id", "cost_price", "product_status"]], on="product_id", how="left")
inv["inventory_value"] = inv["available_stock"] * inv["cost_price"]
inv["stock_cover_ratio"] = (inv["available_stock"] / inv["reorder_level"]).round(2)
# Rule that reproduces your inventory_status exactly: 0 = Out of Stock,
# below reorder_level = Low Stock, above 1,000 units = Overstock
inv["stock_flag"] = np.select(
    [inv["available_stock"] == 0, inv["available_stock"] < inv["reorder_level"],
     inv["available_stock"] > 1000],
    ["Out of Stock", "Low Stock", "Overstock"], default="In Stock")
inv["discontinued_but_stocked"] = (inv["product_status"] == "Discontinued") & (inv["available_stock"] > 0)
t["inventory"] = inv.drop(columns=["cost_price", "product_status"])

# 4. Integrity checks: every number below should be 0
def orphans(child, col, parent, pcol=None):
    pcol = pcol or col
    return int((~t[child][col].isin(t[parent][pcol])).sum())

checks = {
    "products.category_id": orphans("products", "category_id", "categories"),
    "products.supplier_id": orphans("products", "supplier_id", "suppliers"),
    "inventory.product_id": orphans("inventory", "product_id", "products"),
    "inventory.warehouse_id": orphans("inventory", "warehouse_id", "warehouses"),
    "orders.customer_id": orphans("orders", "customer_id", "customers"),
    "order_items.order_id": orphans("order_items", "order_id", "orders"),
    "order_items.product_id": orphans("order_items", "product_id", "products"),
    "shipment.order_id": orphans("shipment", "order_id", "orders"),
    "shipment.warehouse_id": orphans("shipment", "warehouse_id", "warehouses"),
    "risk_events.shipment_id": orphans("risk_events", "shipment_id", "shipment"),
    "risk_events.supplier_id": orphans("risk_events", "supplier_id", "suppliers"),
    "risk_events.product_id": orphans("risk_events", "product_id", "products"),
    "risk_events.warehouse_id": orphans("risk_events", "warehouse_id", "warehouses"),
}
print("ORPHAN CHECKS (expect all 0)")
for k, v in checks.items():
    print(f"  {k:28s}{v}")
print("DUPLICATE ROWS:", {n: int(d.duplicated().sum()) for n, d in t.items()})
print("MISSING VALUES:", {n: d.isna().sum()[d.isna().sum() > 0].to_dict() for n, d in t.items() if d.isna().any().any()})

# 5. Make the CSVs MySQL-friendly: flags as 0/1 integers, nullable whole numbers
#    without ".0", and Unix line endings so LOAD DATA works on Windows too
for n, d in t.items():
    for col in d.columns:
        if d[col].dtype == bool:
            d[col] = d[col].astype(int)
for col in ["delivery_days", "delivery_rating", "is_late"]:
    for n in ["shipment", "shipping_risk"]:
        if col in t[n].columns:
            t[n][col] = t[n][col].astype("Int64")

# 6. Export cleaned files (ISO dates so MySQL, Power BI and Excel all read them correctly)
for n, d in t.items():
    d.to_csv(OUT / f"cleaned_{n}.csv", index=False, date_format="%Y-%m-%d", lineterminator="\n")
print("Exported", len(t), "files to", OUT)
print("Check: total final_amount =", round(t["orders"]["final_amount"].sum(), 2))
print("Check: late rate % =", round(t["shipment"]["is_late"].mean() * 100, 1))
print("Check: inventory_value =", round(t["inventory"]["inventory_value"].sum()))
print("Check: stock_flag matches inventory_status on", int((t["inventory"]["stock_flag"] == t["inventory"]["inventory_status"]).sum()), "of", len(t["inventory"]), "rows")
print("Check: under-18 at registration =", int(t["customers"]["flag_under18_at_reg"].sum()))
