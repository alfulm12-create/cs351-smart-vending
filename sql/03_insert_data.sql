-- =============================================================
-- CS351 - Smart Vending Machine Management System
-- Deliverable 3 - Sample Data
-- Note: dates are written relative to the day the script is run
-- (CURDATE()), so expiry and low-stock alerts always look
-- realistic on demo day.
-- Sales are inserted AFTER the batches, so trigger T2 reduces
-- QuantityRemaining automatically (FR6).
-- =============================================================
USE vending_db;

-- ---------- Location (6) ----------
-- Location 6 has no machines yet (useful for OUTER JOIN queries)
INSERT INTO Location (LocationID, LocationName, Address) VALUES
(1, 'UPM Main Building',          'University of Prince Mugrin, King Khalid Rd, Madinah'),
(2, 'King Fahad Hospital Lobby',  'Al Jamiah District, Madinah'),
(3, 'Al Rashid Mega Mall',        'King Abdullah Rd, Madinah'),
(4, 'Madinah Airport Gate B',     'Prince Mohammed bin Abdulaziz Airport, Madinah'),
(5, 'Al Noor Mall Food Court',    'Al Khalidiyah District, Madinah'),
(6, 'Quba Business Center',       'Quba Rd, Madinah');

-- ---------- Supplier (5) ----------
-- Supplier 5 supplies no products yet; Supplier 4 has no email
INSERT INTO Supplier (SupplierID, SupplierName, Phone, Email) VALUES
(1, 'Al Madinah Foods Co.',   '0148261100', 'orders@madinahfoods.sa'),
(2, 'Fresh Bake Bakery',      '0148439922', 'sales@freshbake.sa'),
(3, 'Gulf Beverages Co.',     '0126670450', 'supply@gulfbev.sa'),
(4, 'Healthy Bites Est.',     '0551234567', NULL),
(5, 'Desert Snacks Trading',  '0509876543', 'info@desertsnacks.sa');

-- ---------- Technician (4) ----------
-- Technician 4 has no visits yet
INSERT INTO Technician (TechnicianID, TechnicianName, Phone) VALUES
(1, 'Faisal Al-Harbi',    '0551112233'),
(2, 'Omar Al-Juhani',     '0562223344'),
(3, 'Khalid Al-Mutairi',  '0533334455'),
(4, 'Yasser Al-Sharif',   '0544445566');

-- ---------- Machine (6) ----------
-- Status column uses DEFAULT 'Active' for machines 1-5
INSERT INTO Machine (MachineID, MachineCode, LocationID) VALUES
(1, 'VM-UPM-01', 1),
(2, 'VM-UPM-02', 1),
(3, 'VM-KFH-01', 2),
(4, 'VM-RSH-01', 3),
(5, 'VM-AIR-01', 4);
INSERT INTO Machine (MachineID, MachineCode, Status, LocationID) VALUES
(6, 'VM-NOR-01', 'Inactive', 5);

-- ---------- Product (13) ----------
-- Product 13 is not stocked in any machine yet
INSERT INTO Product (ProductID, ProductName, Category, CurrentPrice, Calories, SupplierID) VALUES
(1,  'Chicken Sandwich',     'Sandwich', 12.00, 420, 1),
(2,  'Halloumi Sandwich',    'Sandwich', 11.00, 380, 1),
(3,  'Tuna Wrap',            'Sandwich', 13.50, 350, 1),
(4,  'Greek Salad',          'Salad',    15.00, 210, 4),
(5,  'Fruit Cup',            'Salad',     9.00, 120, 4),
(6,  'Orange Juice 300ml',   'Beverage',  5.00, 140, 3),
(7,  'Mineral Water 500ml',  'Beverage',  1.50,   0, 3),
(8,  'Cold Coffee Latte',    'Beverage',  8.00, 190, 3),
(9,  'Laban 250ml',          'Dairy',     2.50, 110, 3),
(10, 'Butter Croissant',     'Bakery',    6.00, 270, 2),
(11, 'Zaatar Manakish',      'Bakery',    7.00, 310, 2),
(12, 'Protein Bar',          'Snack',    10.00, 200, 4),
(13, 'Date Maamoul',         'Snack',     4.00, 160, 2);

-- ---------- MachineStock (24) ----------
INSERT INTO MachineStock (MachineID, ProductID, MinimumStockLevel) VALUES
(1, 1, 5), (1, 6, 5), (1, 7, 10), (1, 10, 4), (1, 12, 3),
(2, 2, 5), (2, 8, 4), (2, 7, 10), (2, 11, 4),
(3, 4, 3), (3, 5, 4), (3, 7, 10), (3, 9, 6),
(4, 3, 4), (4, 6, 5), (4, 8, 4),
(5, 7, 10), (5, 8, 4), (5, 12, 3),
(6, 7, 10), (6, 10, 4);
-- these two use the DEFAULT minimum level (5)
INSERT INTO MachineStock (MachineID, ProductID) VALUES
(4, 1);
INSERT INTO MachineStock (MachineID, ProductID, MinimumStockLevel) VALUES
(2, 6, 5),
(3, 12, 3);   -- newly assigned, no batch loaded yet

-- ---------- StockBatch (25) ----------
-- QuantityRemaining starts at the loaded quantity; sales reduce it.
INSERT INTO StockBatch (BatchID, MachineID, ProductID, LoadedDate, ExpiryDate, QuantityRemaining) VALUES
(1,  1, 1,  CURDATE() - INTERVAL 3 DAY,  CURDATE() + INTERVAL 2 DAY,   20),
(2,  1, 6,  CURDATE() - INTERVAL 10 DAY, CURDATE() + INTERVAL 20 DAY,  24),
(3,  1, 7,  CURDATE() - INTERVAL 20 DAY, CURDATE() + INTERVAL 300 DAY, 40),
(4,  1, 10, CURDATE() - INTERVAL 2 DAY,  CURDATE() + INTERVAL 3 DAY,   12),
(5,  1, 12, CURDATE() - INTERVAL 15 DAY, CURDATE() + INTERVAL 150 DAY, 15),
(6,  2, 2,  CURDATE() - INTERVAL 4 DAY,  CURDATE() - INTERVAL 1 DAY,   15),  -- expired
(7,  2, 2,  CURDATE() - INTERVAL 1 DAY,  CURDATE() + INTERVAL 4 DAY,   15),
(8,  2, 8,  CURDATE() - INTERVAL 12 DAY, CURDATE() + INTERVAL 25 DAY,  20),
(9,  2, 7,  CURDATE() - INTERVAL 20 DAY, CURDATE() + INTERVAL 300 DAY, 40),
(10, 2, 11, CURDATE() - INTERVAL 2 DAY,  CURDATE() + INTERVAL 2 DAY,   10),
(11, 3, 4,  CURDATE() - INTERVAL 3 DAY,  CURDATE() + INTERVAL 1 DAY,   10),
(12, 3, 5,  CURDATE() - INTERVAL 2 DAY,  CURDATE() + INTERVAL 3 DAY,   12),
(13, 3, 7,  CURDATE() - INTERVAL 25 DAY, CURDATE() + INTERVAL 290 DAY, 48),
(14, 3, 9,  CURDATE() - INTERVAL 8 DAY,  CURDATE() + INTERVAL 6 DAY,   18),
(15, 4, 1,  CURDATE() - INTERVAL 5 DAY,  CURDATE() + INTERVAL 1 DAY,   20),
(16, 4, 3,  CURDATE() - INTERVAL 4 DAY,  CURDATE() + INTERVAL 2 DAY,   16),
(17, 4, 6,  CURDATE() - INTERVAL 9 DAY,  CURDATE() + INTERVAL 21 DAY,  24),
(18, 4, 8,  CURDATE() - INTERVAL 14 DAY, CURDATE() + INTERVAL 30 DAY,  20),
(19, 5, 7,  CURDATE() - INTERVAL 30 DAY, CURDATE() + INTERVAL 280 DAY, 40),
(20, 5, 8,  CURDATE() - INTERVAL 20 DAY, CURDATE() + INTERVAL 20 DAY,  20),
(21, 5, 12, CURDATE() - INTERVAL 30 DAY, CURDATE() + INTERVAL 120 DAY, 15),
(22, 6, 7,  CURDATE() - INTERVAL 40 DAY, CURDATE() + INTERVAL 270 DAY, 30),
(23, 6, 10, CURDATE() - INTERVAL 12 DAY, CURDATE() - INTERVAL 8 DAY,   10),  -- expired
(24, 1, 1,  CURDATE() - INTERVAL 8 DAY,  CURDATE() - INTERVAL 3 DAY,   20),  -- expired
(25, 2, 6,  CURDATE() - INTERVAL 6 DAY,  CURDATE() + INTERVAL 18 DAY,  24);

-- ---------- Sale (66) ----------
-- Batch 24 was sold at the old price (11.00) before the chicken
-- sandwich price changed to 12.00 -> shows why UnitPriceAtSale exists.
INSERT INTO Sale (BatchID, SaleDateTime, Quantity, UnitPriceAtSale, PaymentMethod) VALUES
-- Machine 1
(24, TIMESTAMP(CURDATE() - INTERVAL 7 DAY,  '10:00:00'), 4, 11.00, 'Card'),
(24, TIMESTAMP(CURDATE() - INTERVAL 5 DAY,  '12:15:00'), 5, 11.00, 'Cash'),
(24, TIMESTAMP(CURDATE() - INTERVAL 4 DAY,  '13:20:00'), 3, 11.00, 'Card'),
(1,  TIMESTAMP(CURDATE() - INTERVAL 3 DAY,  '09:10:00'), 2, 12.00, 'Card'),
(1,  TIMESTAMP(CURDATE() - INTERVAL 2 DAY,  '12:30:00'), 3, 12.00, 'Card'),
(1,  TIMESTAMP(CURDATE() - INTERVAL 1 DAY,  '13:05:00'), 2, 12.00, 'Cash'),
(1,  TIMESTAMP(CURDATE() - INTERVAL 1 DAY,  '16:40:00'), 1, 12.00, 'Card'),
(2,  TIMESTAMP(CURDATE() - INTERVAL 9 DAY,  '08:30:00'), 3, 5.00,  'Card'),
(2,  TIMESTAMP(CURDATE() - INTERVAL 6 DAY,  '11:45:00'), 4, 5.00,  'Cash'),
(2,  TIMESTAMP(CURDATE() - INTERVAL 2 DAY,  '15:10:00'), 2, 5.00,  'Card'),
(3,  TIMESTAMP(CURDATE() - INTERVAL 18 DAY, '10:20:00'), 6, 1.50,  'Cash'),
(3,  TIMESTAMP(CURDATE() - INTERVAL 12 DAY, '11:00:00'), 5, 1.50,  'Card'),
(3,  TIMESTAMP(CURDATE() - INTERVAL 7 DAY,  '14:35:00'), 8, 1.50,  'Cash'),
(3,  TIMESTAMP(CURDATE() - INTERVAL 3 DAY,  '09:50:00'), 6, 1.50,  'Card'),
(3,  TIMESTAMP(CURDATE() - INTERVAL 1 DAY,  '12:10:00'), 4, 1.50,  'Cash'),
(4,  TIMESTAMP(CURDATE() - INTERVAL 2 DAY,  '07:45:00'), 3, 6.00,  'Card'),
(4,  TIMESTAMP(CURDATE() - INTERVAL 1 DAY,  '08:10:00'), 4, 6.00,  'Card'),
(5,  TIMESTAMP(CURDATE() - INTERVAL 14 DAY, '15:00:00'), 4, 10.00, 'Card'),
(5,  TIMESTAMP(CURDATE() - INTERVAL 10 DAY, '17:25:00'), 3, 10.00, 'Card'),
(5,  TIMESTAMP(CURDATE() - INTERVAL 6 DAY,  '18:05:00'), 3, 10.00, 'Cash'),
(5,  TIMESTAMP(CURDATE() - INTERVAL 2 DAY,  '16:15:00'), 3, 10.00, 'Card'),
-- Machine 2
(6,  TIMESTAMP(CURDATE() - INTERVAL 4 DAY,  '12:00:00'), 4, 11.00, 'Card'),
(6,  TIMESTAMP(CURDATE() - INTERVAL 3 DAY,  '13:30:00'), 5, 11.00, 'Cash'),
(6,  TIMESTAMP(CURDATE() - INTERVAL 1 DAY,  '12:45:00'), 3, 11.00, 'Card'),
(7,  TIMESTAMP(CURDATE() - INTERVAL 1 DAY,  '14:00:00'), 2, 11.00, 'Card'),
(8,  TIMESTAMP(CURDATE() - INTERVAL 11 DAY, '09:15:00'), 3, 8.00,  'Card'),
(8,  TIMESTAMP(CURDATE() - INTERVAL 8 DAY,  '10:40:00'), 4, 8.00,  'Card'),
(8,  TIMESTAMP(CURDATE() - INTERVAL 5 DAY,  '08:55:00'), 2, 8.00,  'Cash'),
(8,  TIMESTAMP(CURDATE() - INTERVAL 2 DAY,  '09:30:00'), 3, 8.00,  'Card'),
(9,  TIMESTAMP(CURDATE() - INTERVAL 15 DAY, '11:10:00'), 5, 1.50,  'Cash'),
(9,  TIMESTAMP(CURDATE() - INTERVAL 9 DAY,  '13:00:00'), 6, 1.50,  'Card'),
(9,  TIMESTAMP(CURDATE() - INTERVAL 4 DAY,  '15:20:00'), 7, 1.50,  'Cash'),
(10, TIMESTAMP(CURDATE() - INTERVAL 2 DAY,  '07:30:00'), 4, 7.00,  'Card'),
(10, TIMESTAMP(CURDATE() - INTERVAL 1 DAY,  '07:50:00'), 3, 7.00,  'Cash'),
(25, TIMESTAMP(CURDATE() - INTERVAL 5 DAY,  '10:05:00'), 3, 5.00,  'Card'),
(25, TIMESTAMP(CURDATE() - INTERVAL 2 DAY,  '11:30:00'), 2, 5.00,  'Cash'),
-- Machine 3
(11, TIMESTAMP(CURDATE() - INTERVAL 3 DAY,  '12:20:00'), 3, 15.00, 'Card'),
(11, TIMESTAMP(CURDATE() - INTERVAL 2 DAY,  '13:10:00'), 3, 15.00, 'Card'),
(11, TIMESTAMP(CURDATE() - INTERVAL 1 DAY,  '12:50:00'), 2, 15.00, 'Card'),
(12, TIMESTAMP(CURDATE() - INTERVAL 2 DAY,  '10:30:00'), 2, 9.00,  'Cash'),
(12, TIMESTAMP(CURDATE() - INTERVAL 1 DAY,  '11:15:00'), 3, 9.00,  'Card'),
(13, TIMESTAMP(CURDATE() - INTERVAL 22 DAY, '09:00:00'), 8, 1.50,  'Cash'),
(13, TIMESTAMP(CURDATE() - INTERVAL 16 DAY, '10:45:00'), 10, 1.50, 'Card'),
(13, TIMESTAMP(CURDATE() - INTERVAL 10 DAY, '14:30:00'), 9, 1.50,  'Cash'),
(13, TIMESTAMP(CURDATE() - INTERVAL 4 DAY,  '16:00:00'), 7, 1.50,  'Card'),
(14, TIMESTAMP(CURDATE() - INTERVAL 7 DAY,  '08:20:00'), 3, 2.50,  'Cash'),
(14, TIMESTAMP(CURDATE() - INTERVAL 5 DAY,  '09:40:00'), 4, 2.50,  'Card'),
(14, TIMESTAMP(CURDATE() - INTERVAL 2 DAY,  '08:05:00'), 3, 2.50,  'Cash'),
-- Machine 4
(15, TIMESTAMP(CURDATE() - INTERVAL 5 DAY,  '13:00:00'), 4, 12.00, 'Card'),
(15, TIMESTAMP(CURDATE() - INTERVAL 4 DAY,  '19:30:00'), 5, 12.00, 'Cash'),
(15, TIMESTAMP(CURDATE() - INTERVAL 3 DAY,  '20:15:00'), 3, 12.00, 'Card'),
(15, TIMESTAMP(CURDATE() - INTERVAL 2 DAY,  '18:40:00'), 4, 12.00, 'Card'),
(16, TIMESTAMP(CURDATE() - INTERVAL 3 DAY,  '14:25:00'), 3, 13.50, 'Card'),
(16, TIMESTAMP(CURDATE() - INTERVAL 1 DAY,  '21:00:00'), 2, 13.50, 'Card'),
(17, TIMESTAMP(CURDATE() - INTERVAL 8 DAY,  '17:10:00'), 5, 5.00,  'Cash'),
(17, TIMESTAMP(CURDATE() - INTERVAL 3 DAY,  '19:05:00'), 4, 5.00,  'Card'),
(18, TIMESTAMP(CURDATE() - INTERVAL 13 DAY, '16:30:00'), 4, 8.00,  'Card'),
(18, TIMESTAMP(CURDATE() - INTERVAL 9 DAY,  '18:20:00'), 5, 8.00,  'Card'),
(18, TIMESTAMP(CURDATE() - INTERVAL 6 DAY,  '20:45:00'), 3, 8.00,  'Cash'),
(18, TIMESTAMP(CURDATE() - INTERVAL 2 DAY,  '17:55:00'), 4, 8.00,  'Card'),
-- Machine 5 (sales happened before it went into maintenance)
(19, TIMESTAMP(CURDATE() - INTERVAL 28 DAY, '06:40:00'), 6, 1.50,  'Cash'),
(19, TIMESTAMP(CURDATE() - INTERVAL 20 DAY, '07:15:00'), 5, 1.50,  'Cash'),
(19, TIMESTAMP(CURDATE() - INTERVAL 14 DAY, '05:50:00'), 4, 1.50,  'Card'),
(20, TIMESTAMP(CURDATE() - INTERVAL 19 DAY, '06:10:00'), 3, 8.00,  'Card'),
(20, TIMESTAMP(CURDATE() - INTERVAL 15 DAY, '06:35:00'), 2, 8.00,  'Card'),
(21, TIMESTAMP(CURDATE() - INTERVAL 25 DAY, '07:00:00'), 2, 10.00, 'Card');

-- Machine 5's cooling unit failed, so it was set to Maintenance
UPDATE Machine SET Status = 'Maintenance' WHERE MachineID = 5;

-- ---------- Visit (17) ----------
INSERT INTO Visit (MachineID, TechnicianID, VisitDateTime, VisitType, Notes) VALUES
(6, 2, TIMESTAMP(CURDATE() - INTERVAL 40 DAY, '08:00:00'), 'Refill',      'First load of water'),
(5, 3, TIMESTAMP(CURDATE() - INTERVAL 30 DAY, '05:30:00'), 'Refill',      'Loaded water and protein bars'),
(3, 2, TIMESTAMP(CURDATE() - INTERVAL 25 DAY, '08:30:00'), 'Refill',      NULL),
(1, 1, TIMESTAMP(CURDATE() - INTERVAL 20 DAY, '07:45:00'), 'Refill',      'Loaded water'),
(2, 1, TIMESTAMP(CURDATE() - INTERVAL 20 DAY, '08:15:00'), 'Refill',      NULL),
(1, 1, TIMESTAMP(CURDATE() - INTERVAL 15 DAY, '07:40:00'), 'Refill',      'Loaded protein bars'),
(4, 2, TIMESTAMP(CURDATE() - INTERVAL 14 DAY, '09:00:00'), 'Refill',      NULL),
(2, 2, TIMESTAMP(CURDATE() - INTERVAL 12 DAY, '08:00:00'), 'Refill',      'Loaded cold coffee'),
(6, 3, TIMESTAMP(CURDATE() - INTERVAL 12 DAY, '10:00:00'), 'Maintenance', 'Very low sales; machine switched off'),
(3, 3, TIMESTAMP(CURDATE() - INTERVAL 10 DAY, '11:30:00'), 'Maintenance', 'Coin acceptor cleaned'),
(3, 3, TIMESTAMP(CURDATE() - INTERVAL 8 DAY,  '07:30:00'), 'Refill',      NULL),
(1, 1, TIMESTAMP(CURDATE() - INTERVAL 8 DAY,  '07:30:00'), 'Refill',      NULL),
(4, 2, TIMESTAMP(CURDATE() - INTERVAL 5 DAY,  '08:45:00'), 'Refill',      'Loaded fresh sandwiches'),
(2, 1, TIMESTAMP(CURDATE() - INTERVAL 4 DAY,  '07:20:00'), 'Refill',      NULL),
(1, 1, TIMESTAMP(CURDATE() - INTERVAL 3 DAY,  '07:15:00'), 'Refill',      'Loaded fresh sandwiches'),
(3, 2, TIMESTAMP(CURDATE() - INTERVAL 3 DAY,  '07:00:00'), 'Refill',      'Loaded salads'),
(5, 3, TIMESTAMP(CURDATE() - INTERVAL 2 DAY,  '06:00:00'), 'Maintenance', 'Cooling unit not keeping temperature; machine set to Maintenance');
