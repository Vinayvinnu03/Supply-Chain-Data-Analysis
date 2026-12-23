-- 3.1 Row counts (expect 20, 5000, 500, 25, 5000, 25000, 15000, 44965, 15000, 5000)
SELECT 'categories' AS tbl, COUNT(*) AS n FROM categories
UNION ALL SELECT 'customers',   COUNT(*) FROM customers
UNION ALL SELECT 'suppliers',   COUNT(*) FROM suppliers
UNION ALL SELECT 'warehouses',  COUNT(*) FROM warehouses
UNION ALL SELECT 'products',    COUNT(*) FROM products
UNION ALL SELECT 'inventory',   COUNT(*) FROM inventory
UNION ALL SELECT 'orders',      COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'shipment',    COUNT(*) FROM shipment
UNION ALL SELECT 'risk_events', COUNT(*) FROM risk_events;

-- 3.2 Orphan records (expect 0 in every row; the foreign keys already enforce most of these)
SELECT 'order_items -> orders' AS check_name, COUNT(*) AS orphans
FROM order_items oi LEFT JOIN orders o ON o.order_id = oi.order_id WHERE o.order_id IS NULL
UNION ALL
SELECT 'order_items -> products', COUNT(*)
FROM order_items oi LEFT JOIN products p ON p.product_id = oi.product_id WHERE p.product_id IS NULL
UNION ALL
SELECT 'orders -> customers', COUNT(*)
FROM orders o LEFT JOIN customers c ON c.customer_id = o.customer_id WHERE c.customer_id IS NULL
UNION ALL
SELECT 'shipment -> orders', COUNT(*)
FROM shipment s LEFT JOIN orders o ON o.order_id = s.order_id WHERE o.order_id IS NULL
UNION ALL
SELECT 'risk_events -> shipment', COUNT(*)
FROM risk_events r LEFT JOIN shipment s ON s.shipment_id = r.shipment_id WHERE s.shipment_id IS NULL
UNION ALL
SELECT 'products -> suppliers', COUNT(*)
FROM products p LEFT JOIN suppliers su ON su.supplier_id = p.supplier_id WHERE su.supplier_id IS NULL;

-- 3.3 Parents with no children (informational)
SELECT 'orders without items' AS check_name, COUNT(*) AS n
FROM orders o LEFT JOIN order_items oi ON oi.order_id = o.order_id WHERE oi.order_id IS NULL
UNION ALL
SELECT 'customers with no orders', COUNT(*)
FROM customers c LEFT JOIN orders o ON o.customer_id = c.customer_id WHERE o.customer_id IS NULL
UNION ALL
SELECT 'products never ordered', COUNT(*)
FROM products p LEFT JOIN order_items oi ON oi.product_id = p.product_id WHERE oi.product_id IS NULL;

-- 3.4 Business rules (expect 0 unless noted)
SELECT 'negative quantity or price' AS check_name, COUNT(*) AS n
FROM order_items WHERE quantity <= 0 OR unit_price <= 0
UNION ALL
SELECT 'expected delivery before order date', COUNT(*)
FROM orders WHERE expected_delivery_date < order_date
UNION ALL
SELECT 'delivered before shipped', COUNT(*)
FROM shipment WHERE actual_delivery_date < shipped_date
UNION ALL
SELECT 'risk resolved before event', COUNT(*)
FROM risk_events WHERE resolved_date < event_date
UNION ALL
SELECT 'order total does not tie', COUNT(*)
FROM orders WHERE ABS(final_amount - (subtotal - discount_amount + tax_amount + shipping_amount)) > 0.02
UNION ALL
SELECT 'selling price below cost', COUNT(*)
FROM products WHERE selling_price < cost_price
UNION ALL
SELECT 'order items with line_total under 10 (expect 105, a symptom of issue 1)', COUNT(*)
FROM order_items WHERE line_total < 10;

-- 3.5 Known data-quality findings (expect 91, 427, 270, 464, 1159)
SELECT 'Delivered orders with Lost shipment' AS finding, COUNT(*) AS n
FROM orders o JOIN shipment s ON s.order_id = o.order_id
WHERE o.order_status = 'Delivered' AND s.shipment_status = 'Lost'
UNION ALL
SELECT 'Delivered orders with Delayed shipment', COUNT(*)
FROM orders o JOIN shipment s ON s.order_id = o.order_id
WHERE o.order_status = 'Delivered' AND s.shipment_status = 'Delayed'
UNION ALL
SELECT 'Customers registered before age 18', SUM(flag_under18_at_reg) FROM customers
UNION ALL
SELECT 'Customers with short postal code', SUM(flag_short_postal) FROM customers
UNION ALL
SELECT 'Stocked rows of discontinued products', SUM(discontinued_but_stocked) FROM inventory;
