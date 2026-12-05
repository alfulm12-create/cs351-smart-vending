-- =============================================================
-- CS351 - Smart Vending Machine Management System
-- Deliverable 3 - Part B: Queries
-- 5+ queries per table, 2+ aggregate functions per table,
-- INNER / LEFT / RIGHT joins, views, GROUP BY and HAVING,
-- subqueries, LIKE, BETWEEN, IN, ORDER BY, LIMIT.
-- [AGG] marks a query that uses an aggregate function.
-- =============================================================
USE vending_db;


-- =============================================================
-- 1) LOCATION
-- =============================================================

-- Q1.1 All locations in alphabetical order
SELECT LocationID, LocationName, Address
FROM Location
ORDER BY LocationName;

-- Q1.2 Search: malls in Madinah (LIKE)
SELECT LocationName, Address
FROM Location
WHERE LocationName LIKE '%Mall%'
  AND Address LIKE '%Madinah%';

-- Q1.3 [AGG] Number of machines in each location, including
--      locations with no machines (LEFT OUTER JOIN + COUNT)
SELECT l.LocationName, COUNT(m.MachineID) AS NumberOfMachines
FROM Location l
LEFT JOIN Machine m ON m.LocationID = l.LocationID
GROUP BY l.LocationID, l.LocationName
ORDER BY NumberOfMachines DESC;

-- Q1.4 [AGG] Total revenue per location, only locations above
--      100 SAR (SUM + GROUP BY + HAVING)  (FR9)
SELECT LocationName,
       SUM(SaleValue) AS TotalRevenue,
       SUM(Quantity)  AS UnitsSold
FROM vw_SalesDetails
GROUP BY LocationName
HAVING SUM(SaleValue) > 100
ORDER BY TotalRevenue DESC;

-- Q1.5 Locations that have no machines yet (outer join + IS NULL)
SELECT l.LocationID, l.LocationName
FROM Location l
LEFT JOIN Machine m ON m.LocationID = l.LocationID
WHERE m.MachineID IS NULL;

-- Q1.6 [AGG] Average sale value at each location
SELECT LocationName,
       COUNT(*)                  AS NumberOfSales,
       ROUND(AVG(SaleValue), 2)  AS AvgSaleValue
FROM vw_SalesDetails
GROUP BY LocationName;


-- =============================================================
-- 2) SUPPLIER
-- =============================================================

-- Q2.1 Suppliers that have no email address (IS NULL)
SELECT SupplierName, Phone
FROM Supplier
WHERE Email IS NULL;

-- Q2.2 [AGG] Number of products and average price per supplier
--      (LEFT JOIN keeps suppliers with no products)
SELECT s.SupplierName,
       COUNT(p.ProductID)            AS NumberOfProducts,
       ROUND(AVG(p.CurrentPrice), 2) AS AvgPrice
FROM Supplier s
LEFT JOIN Product p ON p.SupplierID = s.SupplierID
GROUP BY s.SupplierID, s.SupplierName
ORDER BY NumberOfProducts DESC;

-- Q2.3 [AGG] Units sold and revenue per supplier, only suppliers
--      that sold more than 50 units (HAVING)
SELECT sup.SupplierName,
       SUM(sd.Quantity)  AS UnitsSold,
       SUM(sd.SaleValue) AS Revenue
FROM vw_SalesDetails sd
INNER JOIN Product  p   ON p.ProductID   = sd.ProductID
INNER JOIN Supplier sup ON sup.SupplierID = p.SupplierID
GROUP BY sup.SupplierID, sup.SupplierName
HAVING SUM(sd.Quantity) > 50
ORDER BY Revenue DESC;

-- Q2.4 Suppliers with no products (RIGHT OUTER JOIN)
SELECT s.SupplierID, s.SupplierName
FROM Product p
RIGHT JOIN Supplier s ON s.SupplierID = p.SupplierID
WHERE p.ProductID IS NULL;

-- Q2.5 Suppliers to call: their products are low in stock
SELECT DISTINCT s.SupplierName, s.Phone, a.ProductName, a.MachineCode
FROM vw_LowStockAlerts a
INNER JOIN Product  p ON p.ProductID  = a.ProductID
INNER JOIN Supplier s ON s.SupplierID = p.SupplierID
ORDER BY s.SupplierName;


-- =============================================================
-- 3) TECHNICIAN
-- =============================================================

-- Q3.1 All technicians ordered by name
SELECT TechnicianID, TechnicianName, Phone
FROM Technician
ORDER BY TechnicianName;

-- Q3.2 [AGG] Number of visits per technician, including those
--      with no visits (LEFT JOIN + COUNT)
SELECT t.TechnicianName, COUNT(v.VisitID) AS NumberOfVisits
FROM Technician t
LEFT JOIN Visit v ON v.TechnicianID = t.TechnicianID
GROUP BY t.TechnicianID, t.TechnicianName
ORDER BY NumberOfVisits DESC;

-- Q3.3 [AGG] Last visit date and number of maintenance visits
--      per technician (MAX + SUM)
SELECT t.TechnicianName,
       MAX(v.VisitDateTime)                                  AS LastVisit,
       SUM(CASE WHEN v.VisitType = 'Maintenance' THEN 1 ELSE 0 END) AS MaintenanceVisits
FROM Technician t
INNER JOIN Visit v ON v.TechnicianID = t.TechnicianID
GROUP BY t.TechnicianID, t.TechnicianName;

-- Q3.4 [AGG] Technicians who did both refill and maintenance
--      visits (GROUP BY + HAVING)
SELECT t.TechnicianName, COUNT(DISTINCT v.VisitType) AS VisitTypes
FROM Technician t
INNER JOIN Visit v ON v.TechnicianID = t.TechnicianID
GROUP BY t.TechnicianID, t.TechnicianName
HAVING COUNT(DISTINCT v.VisitType) = 2;

-- Q3.5 Technicians with no visit in the last 7 days (NOT IN subquery)
SELECT TechnicianName, Phone
FROM Technician
WHERE TechnicianID NOT IN (
    SELECT TechnicianID FROM Visit
    WHERE VisitDateTime >= CURDATE() - INTERVAL 7 DAY
);


-- =============================================================
-- 4) MACHINE
-- =============================================================

-- Q4.1 Active machines with their location (INNER JOIN)
SELECT m.MachineCode, m.Status, l.LocationName, l.Address
FROM Machine m
INNER JOIN Location l ON l.LocationID = m.LocationID
WHERE m.Status = 'Active'
ORDER BY m.MachineCode;

-- Q4.2 [AGG] Number of machines in each status
SELECT Status, COUNT(*) AS NumberOfMachines
FROM Machine
GROUP BY Status;

-- Q4.3 [AGG] Revenue ranking of machines (uses view V5)  (FR9)
SELECT MachineCode, LocationName, NumberOfSales, UnitsSold, Revenue
FROM vw_MachineSalesSummary
ORDER BY Revenue DESC;

-- Q4.4 Machines with no sales in the last 3 days (NOT EXISTS)  (FR9)
SELECT m.MachineCode, m.Status
FROM Machine m
WHERE NOT EXISTS (
    SELECT 1
    FROM Sale s
    INNER JOIN StockBatch b ON b.BatchID = s.BatchID
    WHERE b.MachineID = m.MachineID
      AND s.SaleDateTime >= CURDATE() - INTERVAL 3 DAY
);

-- Q4.5 [AGG] Products offered per machine and average minimum
--      level, only machines offering at least 4 products
SELECT m.MachineCode,
       COUNT(ms.ProductID)                AS ProductsOffered,
       ROUND(AVG(ms.MinimumStockLevel),1) AS AvgMinLevel
FROM Machine m
INNER JOIN MachineStock ms ON ms.MachineID = m.MachineID
GROUP BY m.MachineID, m.MachineCode
HAVING COUNT(ms.ProductID) >= 4;


-- =============================================================
-- 5) PRODUCT
-- =============================================================

-- Q5.1 Beverages ordered by price (WHERE + ORDER BY)
SELECT ProductName, CurrentPrice, Calories
FROM Product
WHERE Category = 'Beverage'
ORDER BY CurrentPrice;

-- Q5.2 [AGG] Top 5 best-selling products  (FR9)
SELECT ProductName, SUM(Quantity) AS UnitsSold, SUM(SaleValue) AS Revenue
FROM vw_SalesDetails
GROUP BY ProductID, ProductName
ORDER BY UnitsSold DESC
LIMIT 5;

-- Q5.3 [AGG] Worst-selling products, including products never
--      sold (LEFT JOIN chain + COALESCE)  (FR9)
SELECT p.ProductName, COALESCE(SUM(s.Quantity), 0) AS UnitsSold
FROM Product p
LEFT JOIN StockBatch b ON b.ProductID = p.ProductID
LEFT JOIN Sale s       ON s.BatchID   = b.BatchID
GROUP BY p.ProductID, p.ProductName
ORDER BY UnitsSold ASC
LIMIT 5;

-- Q5.4 [AGG] Price statistics per category (MIN, MAX, AVG),
--      only categories with 2 or more products
SELECT Category,
       COUNT(*)                   AS Products,
       MIN(CurrentPrice)          AS MinPrice,
       MAX(CurrentPrice)          AS MaxPrice,
       ROUND(AVG(CurrentPrice),2) AS AvgPrice
FROM Product
GROUP BY Category
HAVING COUNT(*) >= 2;

-- Q5.5 Products more expensive than the average price (subquery)
SELECT ProductName, Category, CurrentPrice
FROM Product
WHERE CurrentPrice > (SELECT AVG(CurrentPrice) FROM Product)
ORDER BY CurrentPrice DESC;

-- Q5.6 Products sold at a price different from today's price
SELECT DISTINCT sd.ProductName, sd.UnitPriceAtSale, p.CurrentPrice
FROM vw_SalesDetails sd
INNER JOIN Product p ON p.ProductID = sd.ProductID
WHERE sd.UnitPriceAtSale <> p.CurrentPrice;


-- =============================================================
-- 6) MACHINESTOCK
-- =============================================================

-- Q6.1 Products offered in each machine (INNER JOIN of 3 tables)
SELECT m.MachineCode, p.ProductName, ms.MinimumStockLevel
FROM MachineStock ms
INNER JOIN Machine m ON m.MachineID = ms.MachineID
INNER JOIN Product p ON p.ProductID = ms.ProductID
ORDER BY m.MachineCode, p.ProductName;

-- Q6.2 [AGG] Sellable (not expired) stock per machine-product
--      pair (LEFT JOIN + SUM + COALESCE)  (FR4)
SELECT m.MachineCode, p.ProductName,
       COALESCE(SUM(b.QuantityRemaining), 0) AS SellableQty,
       ms.MinimumStockLevel
FROM MachineStock ms
INNER JOIN Machine m ON m.MachineID = ms.MachineID
INNER JOIN Product p ON p.ProductID = ms.ProductID
LEFT JOIN StockBatch b
       ON b.MachineID = ms.MachineID
      AND b.ProductID = ms.ProductID
      AND b.ExpiryDate >= CURDATE()
GROUP BY ms.MachineID, ms.ProductID, m.MachineCode, p.ProductName, ms.MinimumStockLevel
ORDER BY m.MachineCode;

-- Q6.3 Low-stock alerts (uses view V3)  (FR7)
SELECT * FROM vw_LowStockAlerts
ORDER BY SellableQty;

-- Q6.4 [AGG] Products offered in 2 or more machines
SELECT p.ProductName, COUNT(ms.MachineID) AS NumberOfMachines
FROM MachineStock ms
INNER JOIN Product p ON p.ProductID = ms.ProductID
GROUP BY ms.ProductID, p.ProductName
HAVING COUNT(ms.MachineID) >= 2
ORDER BY NumberOfMachines DESC;

-- Q6.5 Stock entries that never had a batch loaded (LEFT JOIN)
SELECT m.MachineCode, p.ProductName
FROM MachineStock ms
INNER JOIN Machine m ON m.MachineID = ms.MachineID
INNER JOIN Product p ON p.ProductID = ms.ProductID
LEFT JOIN StockBatch b ON b.MachineID = ms.MachineID AND b.ProductID = ms.ProductID
WHERE b.BatchID IS NULL;

-- Q6.6 [AGG] Total sellable units and number of low-stock items
--      per machine (uses view V2)
SELECT MachineCode,
       SUM(SellableQty) AS TotalSellableUnits,
       SUM(CASE WHEN SellableQty < MinimumStockLevel THEN 1 ELSE 0 END) AS LowStockItems
FROM vw_SellableStock
GROUP BY MachineID, MachineCode;


-- =============================================================
-- 7) STOCKBATCH
-- =============================================================

-- Q7.1 Expired and soon-to-expire batches (uses view V4)  (FR7)
SELECT * FROM vw_ExpiryAlerts
ORDER BY DaysLeft;

-- Q7.2 Batches loaded in the last 7 days (BETWEEN)  (FR10)
SELECT b.BatchID, m.MachineCode, p.ProductName, b.LoadedDate, b.ExpiryDate
FROM StockBatch b
INNER JOIN Machine m ON m.MachineID = b.MachineID
INNER JOIN Product p ON p.ProductID = b.ProductID
WHERE b.LoadedDate BETWEEN CURDATE() - INTERVAL 7 DAY AND CURDATE()
ORDER BY b.LoadedDate DESC;

-- Q7.3 [AGG] Wasted (expired, unsold) units and their value per
--      machine
SELECT m.MachineCode,
       SUM(b.QuantityRemaining)                  AS WastedUnits,
       SUM(b.QuantityRemaining * p.CurrentPrice) AS WastedValue
FROM StockBatch b
INNER JOIN Machine m ON m.MachineID = b.MachineID
INNER JOIN Product p ON p.ProductID = b.ProductID
WHERE b.ExpiryDate < CURDATE()
  AND b.QuantityRemaining > 0
GROUP BY m.MachineID, m.MachineCode;

-- Q7.4 [AGG] Units sold from each batch and number of sales
--      (LEFT JOIN keeps batches with no sales)
SELECT b.BatchID, p.ProductName, b.QuantityRemaining,
       COUNT(s.SaleID)              AS NumberOfSales,
       COALESCE(SUM(s.Quantity), 0) AS UnitsSold
FROM StockBatch b
INNER JOIN Product p ON p.ProductID = b.ProductID
LEFT JOIN Sale s     ON s.BatchID   = b.BatchID
GROUP BY b.BatchID, p.ProductName, b.QuantityRemaining
ORDER BY UnitsSold DESC;

-- Q7.5 [AGG] Average shelf life (days) per product category
SELECT p.Category,
       ROUND(AVG(DATEDIFF(b.ExpiryDate, b.LoadedDate)), 1) AS AvgShelfLifeDays,
       COUNT(*) AS Batches
FROM StockBatch b
INNER JOIN Product p ON p.ProductID = b.ProductID
GROUP BY p.Category
ORDER BY AvgShelfLifeDays;


-- =============================================================
-- 8) SALE
-- =============================================================

-- Q8.1 Sales of the last 7 days with full details (view V1)  (FR10)
SELECT SaleID, SaleDateTime, MachineCode, ProductName,
       Quantity, UnitPriceAtSale, SaleValue, PaymentMethod
FROM vw_SalesDetails
WHERE SaleDateTime >= CURDATE() - INTERVAL 7 DAY
ORDER BY SaleDateTime DESC;

-- Q8.2 [AGG] Daily revenue for the last 7 days
SELECT DATE(SaleDateTime)          AS SaleDay,
       COUNT(*)                    AS NumberOfSales,
       SUM(Quantity * UnitPriceAtSale) AS Revenue
FROM Sale
WHERE SaleDateTime >= CURDATE() - INTERVAL 7 DAY
GROUP BY DATE(SaleDateTime)
ORDER BY SaleDay;

-- Q8.3 [AGG] Sales count and revenue by payment method
SELECT PaymentMethod,
       COUNT(*)                         AS NumberOfSales,
       SUM(Quantity * UnitPriceAtSale)  AS Revenue,
       ROUND(AVG(Quantity), 2)          AS AvgUnitsPerSale
FROM Sale
GROUP BY PaymentMethod;

-- Q8.4 Sales bigger than the average sale value (subquery)
SELECT SaleID, SaleDateTime, Quantity, UnitPriceAtSale,
       Quantity * UnitPriceAtSale AS SaleValue
FROM Sale
WHERE Quantity * UnitPriceAtSale > (
    SELECT AVG(Quantity * UnitPriceAtSale) FROM Sale
)
ORDER BY SaleValue DESC;

-- Q8.5 [AGG] Monthly sales per machine, only months with revenue
--      above 50 SAR  (FR9)
SELECT MachineCode,
       DATE_FORMAT(SaleDateTime, '%Y-%m') AS SaleMonth,
       SUM(SaleValue) AS Revenue
FROM vw_SalesDetails
GROUP BY MachineCode, DATE_FORMAT(SaleDateTime, '%Y-%m')
HAVING SUM(SaleValue) > 50
ORDER BY MachineCode, SaleMonth;

-- Q8.6 [AGG] Busiest hours of the day
SELECT HOUR(SaleDateTime) AS SaleHour, SUM(Quantity) AS UnitsSold
FROM Sale
GROUP BY HOUR(SaleDateTime)
ORDER BY UnitsSold DESC
LIMIT 5;


-- =============================================================
-- 9) VISIT
-- =============================================================

-- Q9.1 Full visit history, newest first (view V6)  (FR8)
SELECT * FROM vw_VisitHistory
ORDER BY VisitDateTime DESC;

-- Q9.2 Maintenance visits that have notes (IN + IS NOT NULL)
SELECT VisitDateTime, MachineCode, TechnicianName, Notes
FROM vw_VisitHistory
WHERE VisitType IN ('Maintenance')
  AND Notes IS NOT NULL;

-- Q9.3 [AGG] Number of visits per machine and visit type
SELECT m.MachineCode, v.VisitType, COUNT(*) AS NumberOfVisits
FROM Visit v
INNER JOIN Machine m ON m.MachineID = v.MachineID
GROUP BY m.MachineCode, v.VisitType
ORDER BY m.MachineCode, v.VisitType;

-- Q9.4 [AGG] Last refill of each machine and days since then
--      (LEFT JOIN keeps machines that were never refilled)
SELECT m.MachineCode,
       MAX(v.VisitDateTime)                           AS LastRefill,
       DATEDIFF(CURDATE(), MAX(v.VisitDateTime))      AS DaysSinceRefill
FROM Machine m
LEFT JOIN Visit v ON v.MachineID = m.MachineID AND v.VisitType = 'Refill'
GROUP BY m.MachineID, m.MachineCode
ORDER BY DaysSinceRefill DESC;

-- Q9.5 [AGG] Machines with more than 3 visits in the last 30 days
SELECT m.MachineCode, COUNT(v.VisitID) AS VisitsLast30Days
FROM Machine m
INNER JOIN Visit v ON v.MachineID = m.MachineID
WHERE v.VisitDateTime >= CURDATE() - INTERVAL 30 DAY
GROUP BY m.MachineID, m.MachineCode
HAVING COUNT(v.VisitID) > 3;
