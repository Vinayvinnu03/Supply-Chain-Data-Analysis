-- ===== A. GENERAL (questions 1-8) =====
-- A1
SELECT
  (SELECT COUNT(*) FROM customers)   AS customers,
  (SELECT COUNT(*) FROM products)    AS products,
  (SELECT COUNT(*) FROM categories)  AS categories,
  (SELECT COUNT(*) FROM suppliers)   AS suppliers,
  (SELECT COUNT(*) FROM warehouses)  AS warehouses,
  (SELECT COUNT(*) FROM orders)      AS orders,
  (SELECT COUNT(*) FROM shipment)    AS shipments,
  (SELECT COUNT(*) FROM risk_events) AS risk_events;

-- ===== B. ORDERS AND REVENUE (questions 32-37) =====
-- B1 Total, average and net-of-cancellations revenue
SELECT COUNT(*) AS orders,
       ROUND(SUM(final_amount), 2) AS total_order_value,
       ROUND(AVG(final_amount), 2) AS avg_order_value,
       ROUND(SUM(CASE WHEN is_cancelled_or_returned = 0 THEN final_amount ELSE 0 END), 2) AS value_excl_cancel_return
FROM orders;

-- B2 Orders by status
SELECT order_status, COUNT(*) AS orders, ROUND(SUM(final_amount), 2) AS order_value,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_orders
FROM orders GROUP BY order_status ORDER BY orders DESC;

-- B3 Orders and value by month (use for the trend line)
SELECT order_ym, COUNT(*) AS orders, ROUND(SUM(final_amount), 2) AS order_value
FROM orders GROUP BY order_ym ORDER BY order_ym;

-- B4 Busiest months by order count
SELECT order_ym, COUNT(*) AS orders
FROM orders GROUP BY order_ym ORDER BY orders DESC LIMIT 5;

-- B5 Year totals
SELECT order_year, COUNT(*) AS orders, ROUND(SUM(final_amount), 2) AS order_value
FROM orders GROUP BY order_year ORDER BY order_year;

-- B6 Payment method mix
SELECT payment_method, COUNT(*) AS orders, ROUND(SUM(final_amount), 2) AS order_value
FROM orders GROUP BY payment_method ORDER BY orders DESC;

-- B7 High-value orders: top 5% by final_amount
SELECT order_id, customer_id, final_amount
FROM (SELECT order_id, customer_id, final_amount,
             NTILE(20) OVER (ORDER BY final_amount DESC) AS bucket
      FROM orders) x
WHERE bucket = 1 ORDER BY final_amount DESC LIMIT 10;

-- ===== C. CUSTOMERS (questions 11-15) =====
-- C1 Top 10 customers by order value
SELECT o.customer_id, CONCAT(c.first_name, ' ', c.last_name) AS customer,
       c.customer_segment, COUNT(*) AS orders,
       ROUND(SUM(o.final_amount), 2) AS order_value,
       ROUND(AVG(o.final_amount), 2) AS avg_order_value
FROM orders o JOIN customers c ON c.customer_id = o.customer_id
GROUP BY o.customer_id, c.first_name, c.last_name, c.customer_segment
ORDER BY order_value DESC LIMIT 10;

-- C2 Segment comparison
SELECT c.customer_segment, COUNT(DISTINCT c.customer_id) AS customers_with_orders,
       COUNT(*) AS orders, ROUND(AVG(o.final_amount), 0) AS avg_order_value
FROM orders o JOIN customers c ON c.customer_id = o.customer_id
GROUP BY c.customer_segment ORDER BY orders DESC;

-- C3 Top 10 states by number of customers
SELECT state, COUNT(*) AS customers FROM customers GROUP BY state ORDER BY customers DESC LIMIT 10;

-- C4 Top 10 states by order value
SELECT c.state, COUNT(*) AS orders, ROUND(SUM(o.final_amount), 2) AS order_value
FROM orders o JOIN customers c ON c.customer_id = o.customer_id
GROUP BY c.state ORDER BY order_value DESC LIMIT 10;

-- C5 Customer concentration: share of value by customer decile (a window function)
WITH cust AS (
  SELECT customer_id, SUM(final_amount) AS v FROM orders GROUP BY customer_id
), ranked AS (
  SELECT v, NTILE(10) OVER (ORDER BY v DESC) AS decile FROM cust
)
SELECT decile, COUNT(*) AS customers, ROUND(SUM(v), 0) AS order_value,
       ROUND(100 * SUM(v) / SUM(SUM(v)) OVER (), 1) AS pct_of_total
FROM ranked GROUP BY decile ORDER BY decile;

-- ===== D. PRODUCTS AND CATEGORIES (questions 16-20) =====
-- D1 Top 10 products by units ordered
SELECT oi.product_id, p.product_name, SUM(oi.quantity) AS units
FROM order_items oi JOIN products p ON p.product_id = oi.product_id
GROUP BY oi.product_id, p.product_name ORDER BY units DESC LIMIT 10;

-- D2 Top 10 products by net item sales
SELECT oi.product_id, p.product_name, ROUND(SUM(oi.net_item_sales), 0) AS net_item_sales
FROM order_items oi JOIN products p ON p.product_id = oi.product_id
GROUP BY oi.product_id, p.product_name ORDER BY net_item_sales DESC LIMIT 10;

-- D3 Category performance
SELECT c.category_name, SUM(oi.quantity) AS units,
       ROUND(SUM(oi.net_item_sales), 0) AS net_item_sales,
       ROUND(AVG(p.product_rating), 2) AS avg_rating
FROM order_items oi
JOIN products p   ON p.product_id = oi.product_id
JOIN categories c ON c.category_id = p.category_id
GROUP BY c.category_name ORDER BY net_item_sales DESC;

-- D4 Profit view per category (selling price minus cost price, per unit sold)
SELECT c.category_name,
       ROUND(SUM(oi.quantity * (p.selling_price - p.cost_price)), 0) AS gross_margin_at_list
FROM order_items oi
JOIN products p   ON p.product_id = oi.product_id
JOIN categories c ON c.category_id = p.category_id
GROUP BY c.category_name ORDER BY gross_margin_at_list DESC;

-- ===== E. SUPPLIERS (questions 21-25) =====
-- E1 Suppliers by products handled
SELECT su.supplier_id, su.supplier_name, su.supplier_rating, COUNT(*) AS products
FROM products p JOIN suppliers su ON su.supplier_id = p.supplier_id
GROUP BY su.supplier_id, su.supplier_name, su.supplier_rating
ORDER BY products DESC, su.supplier_id LIMIT 10;

-- E2 Late-delivery rate by supplier (order-item grain, minimum 50 item-shipments)
SELECT su.supplier_id, su.supplier_name, COUNT(*) AS item_shipments,
       ROUND(100 * AVG(s.is_late), 1) AS late_pct
FROM order_items oi
JOIN products p  ON p.product_id = oi.product_id
JOIN suppliers su ON su.supplier_id = p.supplier_id
JOIN shipment s  ON s.order_id = oi.order_id
WHERE s.is_late IS NOT NULL
GROUP BY su.supplier_id, su.supplier_name
HAVING COUNT(*) >= 50
ORDER BY late_pct DESC LIMIT 10;

-- E3 Risk events and loss by supplier
SELECT su.supplier_id, su.supplier_name, COUNT(*) AS risk_events,
       ROUND(SUM(r.estimated_loss), 0) AS total_loss
FROM risk_events r JOIN suppliers su ON su.supplier_id = r.supplier_id
GROUP BY su.supplier_id, su.supplier_name ORDER BY total_loss DESC LIMIT 10;

-- E4 Supplier scorecard by country
SELECT su.country, COUNT(*) AS suppliers, ROUND(AVG(su.supplier_rating), 2) AS avg_rating,
       ROUND(AVG(su.lead_time_days), 1) AS avg_lead_time_days
FROM suppliers su GROUP BY su.country ORDER BY avg_lead_time_days DESC;

-- E5 Window function: top risk-loss supplier inside each supplier_category
SELECT supplier_category, supplier_id, supplier_name, total_loss
FROM (
  SELECT su.supplier_category, su.supplier_id, su.supplier_name,
         SUM(r.estimated_loss) AS total_loss,
         RANK() OVER (PARTITION BY su.supplier_category ORDER BY SUM(r.estimated_loss) DESC) AS rnk
  FROM risk_events r JOIN suppliers su ON su.supplier_id = r.supplier_id
  GROUP BY su.supplier_category, su.supplier_id, su.supplier_name
) x WHERE rnk = 1 ORDER BY total_loss DESC;

-- ===== F. INVENTORY AND WAREHOUSES (questions 26-31) =====
-- F1 Stock, value and alert counts by warehouse
SELECT w.warehouse_id, w.warehouse_name, SUM(i.available_stock) AS available_units,
       ROUND(SUM(i.inventory_value), 0) AS inventory_value,
       SUM(CASE WHEN i.stock_flag IN ('Low Stock', 'Out of Stock') THEN 1 ELSE 0 END) AS low_or_out_rows,
       SUM(CASE WHEN i.stock_flag = 'Overstock' THEN 1 ELSE 0 END) AS overstock_rows
FROM inventory i JOIN warehouses w ON w.warehouse_id = i.warehouse_id
GROUP BY w.warehouse_id, w.warehouse_name ORDER BY available_units DESC;

-- F2 Total inventory units and value
SELECT SUM(available_stock) AS available_units, ROUND(SUM(inventory_value), 0) AS inventory_value FROM inventory;

-- F3 Stock status mix
SELECT stock_flag, COUNT(*) AS inventory_rows FROM inventory GROUP BY stock_flag ORDER BY inventory_rows DESC;

-- F4 Stockout watch-list: products that are Low or Out of Stock in 3 or more warehouses, with demand
SELECT i.product_id, p.product_name, COUNT(*) AS warehouses_low,
       COALESCE(d.units_sold, 0) AS units_sold
FROM inventory i
JOIN products p ON p.product_id = i.product_id
LEFT JOIN (SELECT product_id, SUM(quantity) AS units_sold FROM order_items GROUP BY product_id) d
       ON d.product_id = i.product_id
WHERE i.stock_flag IN ('Low Stock', 'Out of Stock')
GROUP BY i.product_id, p.product_name, d.units_sold
HAVING COUNT(*) >= 3
ORDER BY warehouses_low DESC, units_sold DESC LIMIT 10;

-- F5 Out-of-stock rows
SELECT i.inventory_id, i.product_id, p.product_name, i.warehouse_id, i.reorder_level, i.reorder_quantity
FROM inventory i JOIN products p ON p.product_id = i.product_id
WHERE i.stock_flag = 'Out of Stock' ORDER BY i.product_id;

-- F6 Discontinued products that still hold stock (value tied up)
SELECT COUNT(*) AS inventory_rows, ROUND(SUM(inventory_value), 0) AS value_tied_up
FROM inventory WHERE discontinued_but_stocked = 1;

-- ===== G. SHIPMENTS (questions 38-43) =====
-- G1 Shipment status
SELECT shipment_status, COUNT(*) AS shipments,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct
FROM shipment GROUP BY shipment_status ORDER BY shipments DESC;

-- G2 Average delivery days and late rate (known outcomes only)
SELECT ROUND(AVG(delivery_days), 2) AS avg_delivery_days,
       SUM(CASE WHEN is_late = 1 THEN 1 ELSE 0 END) AS late_shipments,
       COUNT(is_late) AS shipments_with_known_outcome,
       ROUND(100 * AVG(is_late), 1) AS late_pct
FROM shipment;

-- G3 By shipping partner
SELECT shipping_partner, COUNT(*) AS shipments, ROUND(AVG(delivery_days), 2) AS avg_days,
       ROUND(100 * AVG(is_late), 1) AS late_pct, ROUND(AVG(delivery_rating), 2) AS avg_rating,
       ROUND(AVG(shipping_cost), 0) AS avg_cost
FROM shipment GROUP BY shipping_partner ORDER BY late_pct DESC;

-- G4 By warehouse (worst 5 by late rate)
SELECT s.warehouse_id, w.warehouse_name, COUNT(*) AS shipments,
       ROUND(100 * AVG(s.is_late), 1) AS late_pct, ROUND(AVG(s.delivery_days), 2) AS avg_days
FROM shipment s JOIN warehouses w ON w.warehouse_id = s.warehouse_id
GROUP BY s.warehouse_id, w.warehouse_name ORDER BY late_pct DESC LIMIT 5;

-- G5 By priority
SELECT shipment_priority, COUNT(*) AS shipments, ROUND(AVG(delivery_days), 2) AS avg_days,
       ROUND(100 * AVG(is_late), 1) AS late_pct
FROM shipment GROUP BY shipment_priority ORDER BY avg_days;

-- G6 Delay reasons (only 750 shipments have one)
SELECT delay_reason, COUNT(*) AS shipments
FROM shipment WHERE delay_reason IS NOT NULL GROUP BY delay_reason ORDER BY shipments DESC;

-- G7 Long routes: customer state vs average delivery days (top 10)
SELECT c.state, COUNT(*) AS delivered, ROUND(AVG(s.delivery_days), 2) AS avg_days
FROM shipment s JOIN orders o ON o.order_id = s.order_id JOIN customers c ON c.customer_id = o.customer_id
WHERE s.delivery_days IS NOT NULL
GROUP BY c.state HAVING COUNT(*) >= 100 ORDER BY avg_days DESC LIMIT 10;

-- ===== H. RISK EVENTS (questions 44-50) =====
-- H1 Totals
SELECT COUNT(*) AS risk_events, SUM(estimated_loss) AS total_loss,
       ROUND(AVG(estimated_loss), 0) AS avg_loss FROM risk_events;

-- H2 By category
SELECT risk_category, COUNT(*) AS events, SUM(estimated_loss) AS total_loss,
       ROUND(100 * SUM(estimated_loss) / SUM(SUM(estimated_loss)) OVER (), 1) AS pct_of_loss
FROM risk_events GROUP BY risk_category ORDER BY total_loss DESC;

-- H3 Top 5 risk types by loss
SELECT risk_type, COUNT(*) AS events, SUM(estimated_loss) AS total_loss
FROM risk_events GROUP BY risk_type ORDER BY total_loss DESC LIMIT 5;

-- H4 By severity
SELECT severity, COUNT(*) AS events, SUM(estimated_loss) AS total_loss
FROM risk_events GROUP BY severity ORDER BY total_loss DESC;

-- H5 By warehouse (risk_events.warehouse_id, top 5)
SELECT r.warehouse_id, w.warehouse_name, COUNT(*) AS events, SUM(r.estimated_loss) AS total_loss
FROM risk_events r JOIN warehouses w ON w.warehouse_id = r.warehouse_id
GROUP BY r.warehouse_id, w.warehouse_name ORDER BY total_loss DESC LIMIT 5;

-- H6 Open exposure: loss still unresolved
SELECT status, COUNT(*) AS events, SUM(estimated_loss) AS total_loss
FROM risk_events GROUP BY status ORDER BY total_loss DESC;

-- H7 Average days to resolve, by category
SELECT risk_category, ROUND(AVG(DATEDIFF(resolved_date, event_date)), 1) AS avg_days_to_resolve
FROM risk_events WHERE resolved_date IS NOT NULL
GROUP BY risk_category ORDER BY avg_days_to_resolve DESC;

-- H8 Root causes
SELECT root_cause, COUNT(*) AS events, SUM(estimated_loss) AS total_loss
FROM risk_events GROUP BY root_cause ORDER BY total_loss DESC;

-- ===== I. OUTLIERS IN SQL (questions 59-62) =====
-- I1 Risk losses more than 3 standard deviations above the mean
SELECT COUNT(*) AS extreme_loss_events
FROM risk_events
WHERE estimated_loss > (SELECT AVG(estimated_loss) + 3 * STDDEV_SAMP(estimated_loss) FROM risk_events);

-- I2 Abnormal delivery durations (z-score above 3)
SELECT COUNT(*) AS extreme_delivery_days
FROM shipment
WHERE delivery_days > (SELECT AVG(delivery_days) + 3 * STDDEV_SAMP(delivery_days) FROM shipment);
