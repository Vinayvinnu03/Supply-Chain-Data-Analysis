# End-to-End Supply Chain Data Analysis

An analysis of a retail supply chain: orders, customers, products, suppliers, warehouses, inventory, shipments and risk events. The work runs through four tools (Python, MySQL, Power BI and Excel), and the headline numbers were calculated independently in SQL, Power BI and Excel and agree in all three.

## Objectives

- Clean and validate 11 CSV files and document the data quality issues.
- Answer business questions on sales, customers, products, suppliers, inventory, shipments and risk.
- Build a six-page Power BI dashboard.
- Reconcile the key figures in Excel as an independent check.

## Tools

| Tool | Used for |
|---|---|
| Python (pandas, scikit-learn) | Cleaning, validation, outlier detection (IQR, Z-score, Isolation Forest) |
| MySQL 8 and Workbench | Schema, loading, integrity checks, about 49 analysis queries |
| Power BI Desktop | Data model, 30 DAX measures, six report pages |
| Excel | Reconciliation checks and six pivot tables |

## Workflow

1. `scripts/clean_data.py` reads `data/raw` and writes `data/processed` (cleaned dates, trimmed text, flags such as `is_late` and `net_item_sales`).
2. `scripts/outliers.py` compares three outlier methods on five numeric columns.
3. `sql/01_schema.sql` to `sql/04_analysis.sql` create the database, load the data, run checks, then run the analysis queries.
4. `supply_chain_dashboard.pbix` holds the Power BI model and report.
5. `supply_chain_excel_checks.xlsx` holds the Checks sheet and six pivots.

## Dataset

11 CSV files: categories (20 rows), customers (5,000), suppliers (500), warehouses (25), products (5,000), inventory (25,000), orders (15,000), order_items (44,965), shipment (15,000), risk_events (5,000) and shipping_risk (5,000, a duplicate of risk_events, not used).

## Data quality findings

1. `order_items.line_total` does not follow quantity x price. It sums to `final_amount` minus shipping, so revenue uses `orders.final_amount` and product sales use a built `net_item_sales`.
2. `shipping_risk.csv` duplicates `risk_events` and is excluded.
3. `shipment` has no supplier id, so supplier delay is traced through order items and products.
4. "Delayed" has two meanings: status = Delayed (600 shipments) versus delivered after the promised date (5,338 of 11,028).
5. Order and shipment statuses contradict each other for some orders (for example 91 Delivered orders with Lost shipments).
6. `risk_events.warehouse_id` matches the shipment warehouse only 4.6% of the time.
7. Dates are text in dd-mm-yyyy format.
8. Stray spaces in column names and text values.
9. 270 customers registered under age 18, and 464 short postal codes.
10. Inventory quirks: 1,159 discontinued products still in stock (about 10.2 billion in value).

## Verified results (SQL = Power BI = Excel)

| Measure | Value |
|---|---|
| Orders | 15,000 |
| Total order value | 785,917,871.52 |
| Average order value | 52,394.52 |
| Value excluding cancelled and returned | 682,926,041.53 |
| Late rate (known deliveries) | 48.4% (5,338 of 11,028) |
| Average delivery days | 5.11 |
| Total risk loss | 168,924,045 |
| Unresolved risk loss | 29,704,288 |
| Inventory units | 15,116,221 |
| Low or out-of-stock inventory rows | 1,778 |

## Key insights

- Demand is flat: 4,158 orders in 1 January to 20 July 2025 versus 4,155 in the same period of 2026.
- Customer value is spread out, not concentrated: the top 10% of customers hold 27.1% of order value.
- Electronics, Appliances and Jewellery together make up 64.0% of net item sales (1.94 billion).
- Late delivery is systemic: 48.4% of delivered shipments are late, and every shipping partner is between 43.5% and 50.1%.
- Logistics risks account for 31.8% of estimated risk loss.

## Dashboard

![Overview](images/01_overview.png)
![Customers](images/02_customers.png)
![Products](images/03_products.png)
![Suppliers](images/04_suppliers.png)
![Inventory](images/05_inventory.png)
![Shipments and risk](images/06_shipments_risk.png)

## Excel reconciliation

![Excel checks](images/excel_checks.png)

## Limitations

- Supplier late rate counts distinct orders per supplier, so it can differ slightly from the SQL order-item version near the 50-shipment cutoff.
- Item-level sales do not reconcile to order totals (finding 1).
- The data starts on 20 July 2024 and ends on 20 July 2026, so the first and last months are part months.

## How to reproduce

```
pip install pandas numpy scikit-learn matplotlib seaborn
python scripts/clean_data.py data/raw data/processed
python scripts/outliers.py data/processed
```

Then run `sql/01_schema.sql` to `sql/04_analysis.sql` in MySQL Workbench, and open the `.pbix` file in Power BI Desktop.
