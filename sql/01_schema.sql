CREATE DATABASE IF NOT EXISTS supply_chain_analysis;
USE supply_chain_analysis;

CREATE TABLE categories (
  category_id   INT PRIMARY KEY,
  category_name VARCHAR(100),
  description   VARCHAR(200),
  status        VARCHAR(20)
);

CREATE TABLE suppliers (
  supplier_id       INT PRIMARY KEY,
  supplier_name     VARCHAR(100),
  supplier_type     VARCHAR(30),
  contact_person    VARCHAR(100),
  email             VARCHAR(120),
  contact_number    BIGINT,
  city              VARCHAR(80),
  country           VARCHAR(50),
  supplier_rating   DECIMAL(3,1),
  lead_time_days    INT,
  status            VARCHAR(20),
  supplier_category VARCHAR(50)
);

CREATE TABLE warehouses (
  warehouse_id     INT PRIMARY KEY,
  warehouse_name   VARCHAR(100),
  city             VARCHAR(80),
  state            VARCHAR(60),
  country          VARCHAR(50),
  warehouse_type   VARCHAR(40),
  storage_capacity INT,
  manager_name     VARCHAR(100),
  contact_number   BIGINT,
  status           VARCHAR(20)
);

CREATE TABLE customers (
  customer_id         INT PRIMARY KEY,
  first_name          VARCHAR(60),
  last_name           VARCHAR(60),
  email               VARCHAR(120),
  phone               BIGINT,
  gender              VARCHAR(10),
  date_of_birth       DATE,
  city                VARCHAR(80),
  state               VARCHAR(60),
  country             VARCHAR(40),
  postal_code         INT,
  customer_segment    VARCHAR(20),
  registration_date   DATE,
  loyalty_level       VARCHAR(20),
  status              VARCHAR(20),
  flag_under18_at_reg TINYINT,
  flag_short_postal   TINYINT
);

CREATE TABLE products (
  product_id       INT PRIMARY KEY,
  product_name     VARCHAR(120),
  category_id      INT,
  supplier_id      INT,
  brand            VARCHAR(60),
  model            VARCHAR(30),
  cost_price       DECIMAL(12,2),
  selling_price    DECIMAL(12,2),
  discount_percent INT,
  profit_margin    INT,
  gst_percent      INT,
  stock_unit       VARCHAR(20),
  weight_kg        DECIMAL(6,2),
  warranty_months  INT,
  launch_date      DATE,
  product_rating   DECIMAL(3,1),
  product_status   VARCHAR(20),
  reorder_level    INT,
  FOREIGN KEY (category_id) REFERENCES categories(category_id),
  FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id)
);

CREATE TABLE inventory (
  inventory_id            INT PRIMARY KEY,
  product_id              INT,
  warehouse_id            INT,
  available_stock         INT,
  reorder_level           INT,
  reorder_quantity        INT,
  reserved_stock          INT,
  damaged_stock           INT,
  last_restock_update     DATE,
  inventory_status        VARCHAR(20),
  inventory_value         DECIMAL(16,2),
  stock_cover_ratio       DECIMAL(8,2),
  stock_flag              VARCHAR(20),
  discontinued_but_stocked TINYINT,
  FOREIGN KEY (product_id)   REFERENCES products(product_id),
  FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id)
);

CREATE TABLE orders (
  order_id                 VARCHAR(12) PRIMARY KEY,
  customer_id              INT,
  order_date               DATE,
  expected_delivery_date   DATE,
  order_status             VARCHAR(20),
  payment_method           VARCHAR(30),
  payment_status           VARCHAR(20),
  shipping_address         VARCHAR(150),
  subtotal                 DECIMAL(12,2),
  discount_amount          DECIMAL(12,2),
  tax_amount               DECIMAL(12,2),
  shipping_amount          DECIMAL(10,2),
  final_amount             DECIMAL(12,2),
  order_year               INT,
  order_month              INT,
  order_ym                 CHAR(7),
  is_cancelled_or_returned TINYINT,
  FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE order_items (
  order_item_id    INT PRIMARY KEY,
  order_id         VARCHAR(12),
  product_id       INT,
  quantity         INT,
  unit_price       DECIMAL(12,2),
  discount_percent INT,
  discount_amount  DECIMAL(12,2),
  tax_amount       DECIMAL(12,2),
  line_total       DECIMAL(12,2),
  net_item_sales   DECIMAL(14,2),
  FOREIGN KEY (order_id)   REFERENCES orders(order_id),
  FOREIGN KEY (product_id) REFERENCES products(product_id)
);

CREATE TABLE shipment (
  shipment_id            VARCHAR(12) PRIMARY KEY,
  order_id               VARCHAR(12),
  warehouse_id           INT,
  shipping_partner       VARCHAR(40),
  shipped_date           DATE,
  expected_delivery_date DATE,
  actual_delivery_date   DATE NULL,
  shipment_status        VARCHAR(20),
  delivery_days          INT NULL,
  shipping_cost          DECIMAL(10,2),
  shipment_priority      VARCHAR(20),
  tracking_status        VARCHAR(30),
  delay_reason           VARCHAR(40) NULL,
  delivery_rating        INT NULL,
  customer_feedback      VARCHAR(20) NULL,
  is_on_time             VARCHAR(10),
  is_late                TINYINT NULL,
  FOREIGN KEY (order_id)     REFERENCES orders(order_id),
  FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id)
);

CREATE TABLE risk_events (
  risk_event_id     VARCHAR(12) PRIMARY KEY,
  shipment_id       VARCHAR(12),
  warehouse_id      INT,
  supplier_id       INT,
  product_id        INT,
  event_date        DATE,
  risk_category     VARCHAR(30),
  risk_type         VARCHAR(50),
  severity          VARCHAR(15),
  impact_area       VARCHAR(30),
  estimated_loss    INT,
  status            VARCHAR(20),
  root_cause        VARCHAR(80),
  resolution_action VARCHAR(80),
  resolved_date     DATE NULL,
  FOREIGN KEY (shipment_id) REFERENCES shipment(shipment_id),
  FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id),
  FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id),
  FOREIGN KEY (product_id)  REFERENCES products(product_id)
);

-- Optional: duplicate of risk_events joined to shipment. Do not sum it with risk_events.
CREATE TABLE shipping_risk (
  shipment_id      VARCHAR(12),
  shipping_partner VARCHAR(40),
  shipment_status  VARCHAR(20),
  delay_reason     VARCHAR(40) NULL,
  delivery_days    INT NULL,
  risk_category    VARCHAR(30),
  severity         VARCHAR(15),
  estimated_loss   INT
);
