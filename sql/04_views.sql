-- =============================================================
-- CS351 - Smart Vending Machine Management System
-- Deliverable 3 - Views
-- =============================================================
USE vending_db;

-- -------------------------------------------------------------
-- V1. Full details of every sale (machine, location, product)
-- -------------------------------------------------------------
CREATE OR REPLACE VIEW vw_SalesDetails AS
SELECT s.SaleID,
       s.SaleDateTime,
       m.MachineID,
       m.MachineCode,
       l.LocationName,
       p.ProductID,
       p.ProductName,
       p.Category,
       s.BatchID,
       s.Quantity,
       s.UnitPriceAtSale,
       s.Quantity * s.UnitPriceAtSale AS SaleValue,
       s.PaymentMethod
FROM Sale s
INNER JOIN StockBatch b ON b.BatchID   = s.BatchID
INNER JOIN Machine    m ON m.MachineID = b.MachineID
INNER JOIN Location   l ON l.LocationID = m.LocationID
INNER JOIN Product    p ON p.ProductID = b.ProductID;

-- -------------------------------------------------------------
-- V2. Sellable stock for every machine-product pair
--     (expired batches are not counted; LEFT JOIN keeps pairs
--      that have no batch at all, showing 0)
-- -------------------------------------------------------------
CREATE OR REPLACE VIEW vw_SellableStock AS
SELECT ms.MachineID,
       m.MachineCode,
       m.Status,
       ms.ProductID,
       p.ProductName,
       ms.MinimumStockLevel,
       COALESCE(SUM(b.QuantityRemaining), 0) AS SellableQty
FROM MachineStock ms
INNER JOIN Machine m ON m.MachineID = ms.MachineID
INNER JOIN Product p ON p.ProductID = ms.ProductID
LEFT  JOIN StockBatch b
       ON  b.MachineID  = ms.MachineID
       AND b.ProductID  = ms.ProductID
       AND b.ExpiryDate >= CURDATE()
GROUP BY ms.MachineID, m.MachineCode, m.Status, ms.ProductID,
         p.ProductName, ms.MinimumStockLevel;

-- -------------------------------------------------------------
-- V3. Low-stock alerts for active machines (FR7)
-- -------------------------------------------------------------
CREATE OR REPLACE VIEW vw_LowStockAlerts AS
SELECT MachineID, MachineCode, ProductID, ProductName,
       SellableQty, MinimumStockLevel
FROM vw_SellableStock
WHERE Status = 'Active'
  AND SellableQty < MinimumStockLevel;

-- -------------------------------------------------------------
-- V4. Expiry alerts: batches that still have units and are
--     expired or expire within 7 days (FR7)
-- -------------------------------------------------------------
CREATE OR REPLACE VIEW vw_ExpiryAlerts AS
SELECT b.BatchID,
       m.MachineCode,
       p.ProductName,
       b.ExpiryDate,
       DATEDIFF(b.ExpiryDate, CURDATE()) AS DaysLeft,
       b.QuantityRemaining,
       CASE WHEN b.ExpiryDate < CURDATE() THEN 'Expired - remove'
            ELSE 'Expiring soon' END AS AlertType
FROM StockBatch b
INNER JOIN Machine m ON m.MachineID = b.MachineID
INNER JOIN Product p ON p.ProductID = b.ProductID
WHERE b.QuantityRemaining > 0
  AND b.ExpiryDate <= CURDATE() + INTERVAL 7 DAY;

-- -------------------------------------------------------------
-- V5. Sales summary per machine (machines with no sales show 0)
-- -------------------------------------------------------------
CREATE OR REPLACE VIEW vw_MachineSalesSummary AS
SELECT m.MachineID,
       m.MachineCode,
       l.LocationName,
       m.Status,
       COUNT(s.SaleID)                                    AS NumberOfSales,
       COALESCE(SUM(s.Quantity), 0)                       AS UnitsSold,
       COALESCE(SUM(s.Quantity * s.UnitPriceAtSale), 0)   AS Revenue
FROM Machine m
INNER JOIN Location l ON l.LocationID = m.LocationID
LEFT  JOIN StockBatch b ON b.MachineID = m.MachineID
LEFT  JOIN Sale s       ON s.BatchID   = b.BatchID
GROUP BY m.MachineID, m.MachineCode, l.LocationName, m.Status;

-- -------------------------------------------------------------
-- V6. Visit history with machine and technician names (FR8)
-- -------------------------------------------------------------
CREATE OR REPLACE VIEW vw_VisitHistory AS
SELECT v.VisitID,
       v.VisitDateTime,
       v.VisitType,
       m.MachineCode,
       l.LocationName,
       t.TechnicianName,
       v.Notes
FROM Visit v
INNER JOIN Machine    m ON m.MachineID    = v.MachineID
INNER JOIN Location   l ON l.LocationID   = m.LocationID
INNER JOIN Technician t ON t.TechnicianID = v.TechnicianID;
