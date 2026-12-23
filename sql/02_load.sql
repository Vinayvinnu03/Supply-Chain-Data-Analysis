-- Run once if LOCAL INFILE is blocked:  SET GLOBAL local_infile = 1;
-- Then reconnect with the option OPT_LOCAL_INFILE=1 (Workbench: Connection > Advanced > Others).
-- Change the folder path below. Use forward slashes, even on Windows.
USE supply_chain_analysis;
SET FOREIGN_KEY_CHECKS = 1;

LOAD DATA LOCAL INFILE 'C:/Supply-Chain-Data-Analysis/data/processed/cleaned_categories.csv'
INTO TABLE categories FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/Supply-Chain-Data-Analysis/data/processed/cleaned_suppliers.csv'
INTO TABLE suppliers FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/Supply-Chain-Data-Analysis/data/processed/cleaned_warehouses.csv'
INTO TABLE warehouses FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/Supply-Chain-Data-Analysis/data/processed/cleaned_customers.csv'
INTO TABLE customers FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/Supply-Chain-Data-Analysis/data/processed/cleaned_products.csv'
INTO TABLE products FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/Supply-Chain-Data-Analysis/data/processed/cleaned_inventory.csv'
INTO TABLE inventory FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/Supply-Chain-Data-Analysis/data/processed/cleaned_orders.csv'
INTO TABLE orders FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/Supply-Chain-Data-Analysis/data/processed/cleaned_order_items.csv'
INTO TABLE order_items FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES;

-- Tables with empty cells: turn '' into NULL while loading
LOAD DATA LOCAL INFILE 'C:/Supply-Chain-Data-Analysis/data/processed/cleaned_shipment.csv'
INTO TABLE shipment FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(shipment_id, order_id, warehouse_id, shipping_partner, shipped_date,
 expected_delivery_date, @actual, shipment_status, @days, shipping_cost,
 shipment_priority, tracking_status, @reason, @rating, @feedback,
 is_on_time, @late)
SET actual_delivery_date = NULLIF(@actual, ''),
    delivery_days        = NULLIF(@days, ''),
    delay_reason         = NULLIF(@reason, ''),
    delivery_rating      = NULLIF(@rating, ''),
    customer_feedback    = NULLIF(@feedback, ''),
    is_late              = NULLIF(@late, '');

LOAD DATA LOCAL INFILE 'C:/Supply-Chain-Data-Analysis/data/processed/cleaned_risk_events.csv'
INTO TABLE risk_events FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(risk_event_id, shipment_id, warehouse_id, supplier_id, product_id, event_date,
 risk_category, risk_type, severity, impact_area, estimated_loss, status,
 root_cause, resolution_action, @resolved)
SET resolved_date = NULLIF(@resolved, '');

LOAD DATA LOCAL INFILE 'C:/Supply-Chain-Data-Analysis/data/processed/cleaned_shipping_risk.csv'
INTO TABLE shipping_risk FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(shipment_id, shipping_partner, shipment_status, @reason, @days,
 risk_category, severity, estimated_loss)
SET delay_reason = NULLIF(@reason, ''), delivery_days = NULLIF(@days, '');
