DROP VIEW IF EXISTS active_customers_view;
DROP TABLE IF EXISTS customers;
CREATE TABLE customers (
  id INT PRIMARY KEY,
  name VARCHAR(100),
  tier VARCHAR(100)
);
INSERT INTO customers (id, name, tier) VALUES
  (1, 'Alice', 'gold'),
  (2, 'Bob', 'silver'),
  (3, 'Cara', 'premium'),
  (4, 'Dina', 'platinum'),
  (5, 'Evan', 'standard'),
  (6, 'Fay', 'suspended'),
  (7, 'Grace', 'gold'),
  (8, 'Grace', 'premium'),
  (9, 'Hugo', NULL),
  (10, 'Iris', 'standard'),
  (11, 'Jon', 'platinum'),
  (12, 'Kim', 'premium');
DROP TABLE IF EXISTS orders;
CREATE TABLE orders (
  id INT PRIMARY KEY,
  order_id INT,
  order_number VARCHAR(100),
  customer_id INT,
  attendee_id INT,
  product_name VARCHAR(100),
  quantity INT,
  status VARCHAR(100),
  total DECIMAL(10,2),
  inserted_at DATETIME(6)
);
INSERT INTO orders (id, order_id, order_number, customer_id, attendee_id, product_name, quantity, status, total, inserted_at) VALUES
  (60, 9001, 'ORD-0037', 6, NULL, 'Monitor', 2, 'processing', 669.25, '2024-02-12 21:30:00'),
  (120, 9002, 'ORD-0074', 11, NULL, 'Desk lamp', 3, 'shipped', 228.25, '2024-01-07 13:15:00'),
  (180, 9003, 'ORD-0014', 5, 1, 'Notebook', 4, 'delivered', 877.50, '2024-03-07 09:30:00'),
  (240, 9004, 'ORD-0051', 10, NULL, 'Webcam', 5, 'returned', 109.00, '2024-01-27 17:15:00'),
  (300, 9005, 'ORD-0088', 4, NULL, 'Headset', 1, 'processing', 1000.00, '2023-12-22 09:35:00'),
  (360, 9006, 'ORD-0028', 9, NULL, 'Cable', 2, 'cancelled', 644.75, '2024-02-16 21:15:00'),
  (420, 9007, 'ORD-0065', 3, NULL, 'Keyboard', 3, 'delivered', 203.75, '2024-01-11 13:35:00'),
  (500, 9008, 'ORD-0005', 8, 2, 'Monitor', 4, 'delivered', 1000.00, '2024-03-11 09:15:00'),
  (540, 9009, 'ORD-0042', 2, NULL, 'Desk lamp', 5, 'delivered', 1600.00, '2024-01-31 17:35:00'),
  (600, 9010, 'ORD-0079', 7, NULL, 'Notebook', 1, 'shipped', 1061.25, '2024-01-01 00:00:00'),
  (660, 9011, 'ORD-0019', 1, NULL, 'Webcam', 2, 'delivered', 620.25, '2024-02-20 21:35:00'),
  (720, 9012, 'ORD-0056', 6, NULL, 'Headset', 3, 'returned', 44.75, '2024-01-15 00:00:00'),
  (780, 9013, 'ORD-0093', 11, NULL, 'Cable', 4, 'processing', 828.50, '2024-03-15 09:35:00'),
  (840, 9014, 'ORD-0033', 5, NULL, 'Keyboard', 5, 'cancelled', 387.50, '2024-02-01 00:00:00'),
  (900, 9015, 'ORD-0070', 10, NULL, 'Monitor', 1, 'delivered', 1036.75, '2023-12-30 09:40:00'),
  (960, 9016, 'ORD-0010', NULL, NULL, 'Desk lamp', 2, 'delivered', 595.75, '2024-02-24 21:20:00'),
  (1000, 9017, 'ORD-0047', 9, NULL, 'Notebook', 3, 'processing', 154.75, '2024-01-19 13:40:00'),
  (1080, 9018, 'ORD-0084', 3, 1, 'Webcam', 4, 'shipped', 804.00, '2024-03-19 09:20:00'),
  (1140, 9019, 'ORD-0024', 8, NULL, 'Headset', 5, 'delivered', 363.00, '2024-02-08 17:40:00'),
  (1200, 9020, 'ORD-0061', 2, NULL, 'Cable', 1, 'returned', 253.00, '2024-01-03 09:25:00'),
  (1260, 9021, 'ORD-0001', 7, NULL, 'Keyboard', 2, 'delivered', 2400.50, '2024-02-28 21:40:00'),
  (1320, 9022, 'ORD-0038', 1, NULL, 'Monitor', 3, 'processing', 3200.75, '2024-01-23 13:25:00'),
  (1380, 9023, 'ORD-0075', 6, NULL, 'Desk lamp', 4, 'shipped', 100.00, '2024-03-23 09:40:00'),
  (1440, 9024, 'ORD-0015', 11, NULL, 'Notebook', 5, 'delivered', 338.50, '2024-02-12 17:25:00'),
  (1500, 9025, 'ORD-0052', 5, NULL, 'Webcam', 1, 'processing', 500.00, '2024-01-07 09:45:00'),
  (1560, 9026, 'ORD-0089', 10, NULL, 'Headset', 2, 'shipped', 50.00, '2024-03-03 21:25:00'),
  (1620, 9027, 'ORD-0029', 4, NULL, 'Cable', 3, 'delivered', 105.75, '2024-01-27 13:45:00'),
  (1680, 9028, 'ORD-0066', 9, NULL, 'Keyboard', 4, 'returned', 188.75, '2023-12-18 21:30:00'),
  (1740, 9029, 'ORD-0006', 3, 3, 'Monitor', 5, 'processing', 314.00, '2024-02-16 17:45:00'),
  (1800, 9030, 'ORD-0043', 8, NULL, 'Desk lamp', 1, 'cancelled', 963.25, '2024-01-11 09:30:00'),
  (1860, 9031, 'ORD-0080', 2, NULL, 'Notebook', 2, 'cancelled', NULL, '2024-03-07 21:45:00'),
  (1920, 9032, 'ORD-0020', NULL, NULL, 'Webcam', 3, 'delivered', 268.25, '2024-01-31 13:30:00'),
  (1980, 9033, 'ORD-0057', 1, NULL, 'Headset', 4, 'processing', 730.50, '2023-12-22 21:15:00'),
  (2040, 9034, 'ORD-0094', 6, NULL, 'Cable', 5, 'processing', 750.25, '2024-02-20 17:30:00'),
  (2100, 9035, 'ORD-0034', 11, NULL, 'Keyboard', 1, 'delivered', 938.75, '2024-01-15 09:15:00'),
  (2160, 9036, 'ORD-0071', 4, NULL, 'Monitor', 2, 'processing', 310.50, '2024-03-11 21:30:00'),
  (2220, 9037, 'ORD-0011', 11, NULL, 'Desk lamp', 3, 'processing', 825.00, '2024-02-04 13:15:00'),
  (2280, 9038, 'ORD-0048', 4, NULL, 'Notebook', 4, 'cancelled', 706.00, '2023-12-26 21:35:00'),
  (2340, 9039, 'ORD-0085', 9, NULL, 'Webcam', 5, 'delivered', 265.00, '2024-02-24 17:15:00'),
  (2400, 9040, 'ORD-0025', 3, NULL, 'Headset', 1, 'delivered', 1000.00, '2024-01-19 09:35:00'),
  (2460, 9041, 'ORD-0062', 8, NULL, 'Cable', 2, 'processing', 473.25, '2024-03-15 21:15:00'),
  (2520, 9042, 'ORD-0002', 2, NULL, 'Keyboard', 3, 'shipped', 32.25, '2024-02-08 13:35:00'),
  (2580, 9043, 'ORD-0039', 7, NULL, 'Monitor', 4, 'delivered', 681.50, '2023-12-30 21:20:00'),
  (2640, 9044, 'ORD-0076', 1, NULL, 'Desk lamp', 5, 'returned', 60.00, '2024-02-28 17:35:00'),
  (2700, 9045, 'ORD-0016', 6, NULL, 'Notebook', 1, 'processing', 889.75, '2024-01-23 09:20:00'),
  (2760, 9046, 'ORD-0053', 11, NULL, 'Webcam', 2, 'cancelled', 448.75, '2024-03-19 21:35:00'),
  (2820, 9047, 'ORD-0090', 5, 1, 'Headset', 3, 'delivered', 1098.00, '2024-02-12 13:20:00'),
  (2880, 9048, 'ORD-0030', NULL, NULL, 'Cable', 4, 'delivered', 657.00, '2024-01-03 21:40:00'),
  (2940, 9049, 'ORD-0067', 4, NULL, 'Keyboard', 5, 'processing', 216.00, '2024-03-03 17:20:00'),
  (3000, 9050, 'ORD-0007', 99, NULL, 'Monitor', 1, 'shipped', 865.25, '2024-01-27 09:40:00'),
  (3060, 9051, 'ORD-0044', 3, NULL, 'Desk lamp', 2, 'delivered', 424.25, '2023-12-18 17:25:00'),
  (3120, 9052, 'ORD-0081', 8, NULL, 'Notebook', 3, 'returned', 268.25, '2024-02-16 13:40:00'),
  (3180, 9053, 'ORD-0021', 2, NULL, 'Webcam', 4, 'processing', 632.50, '2024-01-07 21:25:00'),
  (3240, 9054, 'ORD-0058', 7, NULL, 'Headset', 5, 'cancelled', 191.50, '2024-03-07 17:40:00'),
  (3300, 9055, 'ORD-0095', 1, 3, 'Cable', 1, 'delivered', 840.75, '2024-01-31 09:25:00'),
  (3360, 9056, 'ORD-0035', 6, NULL, 'Keyboard', 2, 'delivered', 399.75, '2023-12-22 17:45:00'),
  (3420, 9057, 'ORD-0072', 11, NULL, 'Monitor', 3, 'processing', 1049.00, '2024-02-20 13:25:00'),
  (3480, 9058, 'ORD-0012', 5, NULL, 'Desk lamp', 4, 'shipped', 608.00, '2024-01-11 21:45:00'),
  (3540, 9059, 'ORD-0049', 10, NULL, 'Notebook', 5, 'delivered', 167.00, '2024-03-11 17:25:00'),
  (3600, 9060, 'ORD-0086', 4, NULL, 'Webcam', 1, 'returned', 204.00, '2024-02-04 09:45:00'),
  (3660, 9061, 'ORD-0026', 9, 4, 'Headset', 2, 'processing', 375.25, '2023-12-26 17:30:00'),
  (3720, 9062, 'ORD-0063', 3, 4, 'Cable', 3, 'cancelled', 1024.50, '2024-02-24 13:45:00'),
  (3780, 9063, 'ORD-0003', 8, NULL, 'Keyboard', 4, 'delivered', 583.50, '2024-01-15 21:30:00'),
  (3840, 9064, 'ORD-0040', NULL, NULL, 'Monitor', 5, 'delivered', 142.50, '2024-03-15 17:45:00'),
  (3900, 9065, 'ORD-0077', 7, NULL, 'Desk lamp', 1, 'processing', 791.75, '2024-02-08 09:30:00'),
  (3960, 9066, 'ORD-0017', 1, NULL, 'Notebook', 2, 'shipped', 350.75, '2023-12-30 17:15:00'),
  (4020, 9067, 'ORD-0054', 6, NULL, 'Webcam', 3, 'delivered', 1000.00, '2024-02-28 13:30:00'),
  (4080, 9068, 'ORD-0091', 11, NULL, 'Headset', 4, 'returned', 139.75, '2024-01-19 21:15:00'),
  (4140, 9069, 'ORD-0031', 5, NULL, 'Cable', 5, 'processing', 118.00, '2024-03-19 17:30:00'),
  (4200, 9070, 'ORD-0068', 10, 6, 'Keyboard', 1, 'cancelled', 767.25, '2024-02-12 09:15:00'),
  (4260, 9071, 'ORD-0008', 4, NULL, 'Monitor', 2, 'delivered', 326.25, '2024-01-03 17:35:00'),
  (4320, 9072, 'ORD-0045', 9, NULL, 'Desk lamp', 3, 'delivered', 975.50, '2024-03-03 13:15:00'),
  (4380, 9073, 'ORD-0082', 3, NULL, 'Notebook', 4, 'processing', 534.50, '2024-01-23 21:35:00'),
  (4440, 9074, 'ORD-0022', 8, NULL, 'Webcam', 5, 'shipped', 93.50, '2023-12-18 13:20:00'),
  (4500, 9075, 'ORD-0059', 2, NULL, 'Headset', 1, 'delivered', 742.75, '2024-02-16 09:35:00'),
  (4560, 9076, 'ORD-0096', 7, NULL, 'Cable', 2, 'returned', 75.25, '2024-01-07 17:20:00'),
  (4620, 9077, 'ORD-0036', 1, NULL, 'Keyboard', 3, 'processing', 951.00, '2024-03-07 13:35:00'),
  (4680, 9078, 'ORD-0073', 6, NULL, 'Monitor', 4, 'cancelled', 510.00, '2024-01-27 21:20:00'),
  (4740, 9079, 'ORD-0013', 11, NULL, 'Desk lamp', 5, 'delivered', 69.00, '2023-12-22 13:40:00'),
  (4800, 9080, 'ORD-0050', NULL, NULL, 'Notebook', 1, 'delivered', 718.25, '2024-02-20 09:20:00'),
  (4860, 9081, 'ORD-0087', 10, NULL, 'Webcam', 2, 'processing', 277.25, '2024-01-11 17:40:00'),
  (4920, 9082, 'ORD-0027', 4, NULL, 'Headset', 3, 'shipped', 926.50, '2024-03-11 13:20:00'),
  (5000, 9083, 'ORD-0064', 9, NULL, 'Cable', 4, 'delivered', 485.50, '2024-01-31 21:40:00'),
  (5040, 9084, 'ORD-0004', 3, NULL, 'Keyboard', 5, 'returned', 11.00, '2023-12-26 13:25:00'),
  (5100, 9085, 'ORD-0041', 8, NULL, 'Monitor', 1, 'processing', 693.75, '2024-02-24 09:40:00'),
  (5160, 9086, 'ORD-0078', 2, NULL, 'Desk lamp', 2, 'cancelled', 252.75, '2024-01-15 17:25:00'),
  (5220, 9087, 'ORD-0018', 7, NULL, 'Notebook', 3, 'delivered', 902.00, '2024-03-15 13:40:00'),
  (5280, 9088, 'ORD-0055', 1, NULL, 'Webcam', 4, 'delivered', 461.00, '2024-02-04 21:25:00'),
  (5340, 9089, 'ORD-0092', 6, NULL, 'Headset', 5, 'processing', 20.00, '2023-12-30 13:45:00'),
  (5400, 9090, 'ORD-0032', 11, NULL, 'Cable', 1, 'shipped', 669.25, '2024-02-28 09:25:00'),
  (5460, 9091, 'ORD-0069', 5, NULL, 'Keyboard', 2, 'delivered', 228.25, '2024-01-19 17:45:00'),
  (5520, 9092, 'ORD-0009', 10, NULL, 'Monitor', 3, 'returned', 219.25, '2024-03-19 13:25:00'),
  (5580, 9093, 'ORD-0046', 4, NULL, 'Desk lamp', 4, 'processing', 436.50, '2024-02-08 21:45:00'),
  (5640, 9094, 'ORD-0083', 9, NULL, 'Notebook', 5, 'cancelled', 1085.75, '2024-01-03 13:30:00'),
  (5700, 9095, 'ORD-0023', 3, NULL, 'Webcam', 1, 'delivered', 644.75, '2024-03-03 09:45:00'),
  (5760, 9096, 'ORD-0060', NULL, NULL, 'Headset', 2, 'delivered', 203.75, '2024-01-23 17:30:00');
DROP TABLE IF EXISTS order_items;
CREATE TABLE order_items (
  id INT PRIMARY KEY,
  order_id INT,
  sku VARCHAR(100),
  quantity INT
);
INSERT INTO order_items (id, order_id, sku, quantity) VALUES
  (1, 9003, 'SKU-4', 1),
  (2, 9018, 'SKU-1', 1),
  (3, 9029, 'SKU-6', 1),
  (4, 9029, 'SKU-1', 2),
  (5, 9029, 'SKU-2', 3),
  (6, 9047, 'SKU-6', 1),
  (7, 9047, 'SKU-1', 2),
  (8, 9047, 'SKU-2', 3),
  (9, 9055, 'SKU-2', 1),
  (10, 9055, 'SKU-3', 2),
  (11, 9061, 'SKU-2', 1),
  (12, 9061, 'SKU-3', 2),
  (13, 9062, 'SKU-3', 1),
  (14, 9062, 'SKU-4', 2),
  (15, 9062, 'SKU-5', 3),
  (16, 9070, 'SKU-5', 1),
  (17, 9070, 'SKU-6', 2);
DROP TABLE IF EXISTS archived_orders;
CREATE TABLE archived_orders (
  id INT PRIMARY KEY,
  order_number VARCHAR(100),
  total DECIMAL(10,2),
  inserted_at DATETIME(6)
);
INSERT INTO archived_orders (id, order_number, total, inserted_at) VALUES
  (1, 'ARC-0001', 52.50, '2023-11-07 08:31:00'),
  (2, 'ARC-0002', 65.00, '2023-11-12 08:32:00'),
  (3, 'ARC-0003', 77.50, '2023-11-17 08:33:00'),
  (4, 'ARC-0004', 90.00, '2023-11-22 08:34:00'),
  (5, 'ARC-0005', 102.50, '2023-11-27 08:35:00'),
  (6, 'ARC-0006', 115.00, '2023-12-02 08:36:00'),
  (7, 'ARC-0007', 127.50, '2023-12-07 08:37:00'),
  (8, 'ARC-0008', 140.00, '2023-12-12 08:38:00'),
  (9, 'ARC-0009', 152.50, '2023-12-17 08:39:00'),
  (10, 'ARC-0010', 165.00, '2023-12-22 08:40:00'),
  (11, 'ARC-0011', 177.50, '2023-12-27 08:41:00'),
  (12, 'ARC-0012', 190.00, '2024-01-01 08:42:00'),
  (13, 'ARC-0013', 202.50, '2024-01-06 08:43:00'),
  (14, 'ARC-0014', 215.00, '2024-01-11 08:44:00'),
  (15, 'ARC-0015', 227.50, '2024-01-16 08:45:00'),
  (16, 'ARC-0016', 240.00, '2024-01-21 08:46:00'),
  (17, 'ARC-0017', 252.50, '2024-01-26 08:47:00'),
  (18, 'ARC-0018', 265.00, '2024-01-31 08:48:00'),
  (19, 'ARC-0019', 277.50, '2024-02-05 08:49:00'),
  (20, 'ARC-0020', 290.00, '2024-02-10 08:50:00'),
  (21, 'ARC-0021', 302.50, '2024-02-15 08:51:00'),
  (22, 'ARC-0022', 315.00, '2024-02-20 08:52:00'),
  (23, 'ARC-0023', 327.50, '2024-02-25 08:53:00'),
  (24, 'ARC-0024', 340.00, '2024-03-01 08:54:00'),
  (25, 'ARC-0025', 352.50, '2024-03-06 08:55:00'),
  (100, 'ORD-0074', 228.25, '2024-01-07 13:15:00'),
  (101, 'ORD-0019', 620.25, '2024-02-20 21:35:00'),
  (102, 'ORD-0057', 730.50, '2023-12-22 21:15:00'),
  (103, 'ORD-0012', 608.00, '2024-01-11 21:45:00'),
  (104, 'ORD-0012', 608.00, '2024-01-11 21:45:00'),
  (200, 'ORD-0090', 1103.00, '2023-10-30 12:00:00');
DROP TABLE IF EXISTS first_order_cohorts;
CREATE TABLE first_order_cohorts (
  customer_id INT PRIMARY KEY,
  cohort_start DATETIME(6)
);
INSERT INTO first_order_cohorts (customer_id, cohort_start) VALUES
  (1, '2023-12-22 21:15:00'),
  (2, '2024-01-03 09:25:00'),
  (3, '2023-12-18 17:25:00'),
  (4, '2023-12-22 09:35:00'),
  (5, '2024-01-07 09:45:00'),
  (6, '2023-12-22 17:45:00'),
  (7, '2023-12-30 21:20:00'),
  (8, '2023-12-18 13:20:00'),
  (9, '2023-12-18 21:30:00'),
  (10, '2023-12-30 09:40:00'),
  (11, '2023-12-22 13:40:00'),
  (99, '2024-01-27 09:40:00');
DROP TABLE IF EXISTS premium_customers;
CREATE TABLE premium_customers (
  id INT,
  name VARCHAR(100)
);
INSERT INTO premium_customers (id, name) VALUES
  (1, 'Alice'),
  (1, 'Alice'),
  (1, 'Alice'),
  (3, 'Cara'),
  (4, 'Dina'),
  (90, 'Zed');
DROP TABLE IF EXISTS active_customers;
CREATE TABLE active_customers (
  id INT,
  name VARCHAR(100)
);
INSERT INTO active_customers (id, name) VALUES
  (1, 'Alice'),
  (1, 'Alice'),
  (2, 'Bob'),
  (4, 'Dina'),
  (4, 'Dina'),
  (91, 'Yan');
DROP TABLE IF EXISTS blocked_customers;
CREATE TABLE blocked_customers (
  id INT,
  name VARCHAR(100)
);
INSERT INTO blocked_customers (id, name) VALUES
  (2, 'Bob'),
  (5, 'Evan'),
  (5, 'Evan'),
  (6, 'Other');
DROP TABLE IF EXISTS vendors;
CREATE TABLE vendors (
  id INT PRIMARY KEY,
  name VARCHAR(100),
  tier VARCHAR(100)
);
INSERT INTO vendors (id, name, tier) VALUES
  (1, 'Acme', 'gold'),
  (2, 'Bob', 'silver'),
  (3, 'Acme', 'gold'),
  (4, 'Cara', 'gold');
DROP TABLE IF EXISTS vendor_contacts;
CREATE TABLE vendor_contacts (
  id INT PRIMARY KEY,
  company_name VARCHAR(100),
  segment VARCHAR(100)
);
INSERT INTO vendor_contacts (id, company_name, segment) VALUES
  (1, 'Globex', 'retail'),
  (2, 'Hugo', NULL),
  (3, 'Evan', 'standard'),
  (4, 'Evan', 'retail');
DROP TABLE IF EXISTS events;
CREATE TABLE events (
  event_id INT PRIMARY KEY,
  name VARCHAR(100),
  date DATE
);
INSERT INTO events (event_id, name, date) VALUES
  (1000, 'Spring summit', '2024-03-20'),
  (2000, 'Autumn summit', '2024-09-18'),
  (3000, 'Workshop', '2024-11-05');
DROP TABLE IF EXISTS attendees;
CREATE TABLE attendees (
  attendee_id INT PRIMARY KEY,
  event_id INT,
  name VARCHAR(100),
  email VARCHAR(100)
);
INSERT INTO attendees (attendee_id, event_id, name, email) VALUES
  (1, 1000, 'Ann', 'ann@example.test'),
  (2, 1000, 'Ben', 'ben@example.test'),
  (3, 1000, 'Cat', NULL),
  (4, 2000, 'Dov', 'dov@example.test'),
  (5, 2000, 'Eve', 'eve@example.test'),
  (6, 3000, 'Flo', 'flo@example.test');
DROP TABLE IF EXISTS products;
CREATE TABLE products (
  id INT PRIMARY KEY,
  name VARCHAR(100),
  sku VARCHAR(100),
  price DECIMAL(10,2),
  active BOOLEAN,
  tags JSON,
  metadata JSON
);
INSERT INTO products (id, name, sku, price, active, tags, metadata) VALUES
  (1, 'Wireless charger', 'SKU-1', 49.75, TRUE, '["featured", "electronics"]', '{"warehouse": {"zone": "A1"}, "stock": {"quantity": 12}, "price_band": "premium"}'),
  (2, 'Cable', 'SKU-2', 19.50, TRUE, '["clearance", "electronics"]', '{"warehouse": {"zone": "B2"}, "stock": {"quantity": 3}, "price_band": "budget"}'),
  (3, 'Stand', 'SKU-3', 29.25, FALSE, '["office"]', '{"stock": {"quantity": 0}, "price_band": "standard"}'),
  (4, 'Chargers, wireless pair', 'SKU-4', 89.00, TRUE, '["featured", "clearance", "electronics"]', '{"warehouse": {"zone": "A1"}, "price_band": "premium"}'),
  (5, 'Adapter', 'SKU-5', 9.75, FALSE, '["featured", "clearance"]', '{"warehouse": {"zone": "A1"}, "stock": {"quantity": 40}, "price_band": "budget"}'),
  (6, 'Adapter', 'SKU-6', 12.50, TRUE, '["travel"]', '{"warehouse": {"zone": "C3"}, "stock": {}, "price_band": "premium"}'),
  (7, 'Wireless mouse', 'SKU-7', 24.00, TRUE, '[]', '{"warehouse": {"zone": null}, "stock": {"quantity": null}}'),
  (8, 'Desk', 'SKU-8', 199.00, TRUE, NULL, NULL),
  (9, 'Lamp', 'SKU-9', 35.25, TRUE, '["office", "featured"]', '{"warehouse": {}, "price_band": "standard"}');
DROP TABLE IF EXISTS reviews;
CREATE TABLE reviews (
  id INT PRIMARY KEY,
  product_id INT,
  rating INT
);
INSERT INTO reviews (id, product_id, rating) VALUES
  (1, 1, 5),
  (2, 1, 4),
  (3, 1, 4),
  (4, 2, 3),
  (5, 5, 2),
  (6, 4, NULL),
  (7, 4, 5);
DROP TABLE IF EXISTS employees;
CREATE TABLE employees (
  id INT PRIMARY KEY,
  first_name VARCHAR(100),
  manager_id INT,
  department VARCHAR(100),
  salary DECIMAL(10,2)
);
INSERT INTO employees (id, first_name, manager_id, department, salary) VALUES
  (1, 'Ellen', NULL, 'Sales', 90000.00),
  (2, 'Marco', 1, 'Sales', 85000.00),
  (3, 'Priya', NULL, 'Engineering', 120000.00),
  (4, 'Luis', 3, 'Engineering', 110000.00),
  (5, 'Nora', 2, 'Sales', 70000.00),
  (6, 'Sam', 4, 'Engineering', 95000.00),
  (7, 'Sam', 4, 'Engineering', 95000.00),
  (8, 'Omar', 4, 'Engineering', 88000.00),
  (20, 'LevelA', 1, 'Field', 60000.00),
  (21, 'LevelB', 20, 'Field', 59000.00),
  (22, 'LevelC', 21, 'Field', 58000.00),
  (23, 'LevelD', 22, 'Field', 57000.00),
  (24, 'LevelE', 23, 'Field', 56000.00),
  (25, 'LevelF', 24, 'Field', 55000.00),
  (26, 'LevelG', 25, 'Field', 54000.00),
  (27, 'LevelH', 26, 'Field', 53000.00),
  (28, 'LevelI', 27, 'Field', 52000.00),
  (29, 'LevelJ', 28, 'Field', 51000.00),
  (30, 'LevelK', 29, 'Field', 50000.00),
  (31, 'LevelL', 30, 'Field', 49000.00);
CREATE VIEW active_customers_view AS SELECT id AS customer_id, name, tier FROM customers WHERE tier <> 'suspended';
