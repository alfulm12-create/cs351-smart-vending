-- =============================================================
-- CS351 - Smart Vending Machine Management System
-- Deliverable 3 - Triggers (business rules a CHECK cannot enforce)
-- =============================================================
USE vending_db;

DROP TRIGGER IF EXISTS trg_sale_before_insert;
DROP TRIGGER IF EXISTS trg_sale_after_insert;
DROP TRIGGER IF EXISTS trg_sale_before_update;
DROP TRIGGER IF EXISTS trg_sale_after_update;
DROP TRIGGER IF EXISTS trg_sale_after_delete;
DROP TRIGGER IF EXISTS trg_machine_before_update;
DROP TRIGGER IF EXISTS trg_batch_before_update;

DELIMITER $$

-- -------------------------------------------------------------
-- T1. Before a sale: machine must be Active, sale date must be
--     between LoadedDate and ExpiryDate, and the batch must have
--     enough units. If no price is given, use the current price.
-- -------------------------------------------------------------
CREATE TRIGGER trg_sale_before_insert
BEFORE INSERT ON Sale
FOR EACH ROW
BEGIN
    DECLARE v_status    VARCHAR(20);
    DECLARE v_loaded    DATE;
    DECLARE v_expiry    DATE;
    DECLARE v_remaining INT;
    DECLARE v_price     DECIMAL(10,2);

    SELECT m.Status, b.LoadedDate, b.ExpiryDate, b.QuantityRemaining, p.CurrentPrice
      INTO v_status, v_loaded, v_expiry, v_remaining, v_price
      FROM StockBatch b
      JOIN Machine m ON m.MachineID = b.MachineID
      JOIN Product p ON p.ProductID = b.ProductID
     WHERE b.BatchID = NEW.BatchID;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Batch does not exist.';
    END IF;

    IF v_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sale rejected: machine is not Active.';
    END IF;

    IF DATE(NEW.SaleDateTime) < v_loaded OR DATE(NEW.SaleDateTime) > v_expiry THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sale rejected: sale date is outside the batch loaded/expiry dates.';
    END IF;

    IF NEW.Quantity > v_remaining THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sale rejected: not enough units in this batch.';
    END IF;

    IF NEW.UnitPriceAtSale IS NULL THEN
        SET NEW.UnitPriceAtSale = v_price;
    END IF;
END$$

-- -------------------------------------------------------------
-- T2. After a sale: decrease the stock of the batch (FR6)
-- -------------------------------------------------------------
CREATE TRIGGER trg_sale_after_insert
AFTER INSERT ON Sale
FOR EACH ROW
BEGIN
    UPDATE StockBatch
       SET QuantityRemaining = QuantityRemaining - NEW.Quantity
     WHERE BatchID = NEW.BatchID;
END$$

-- -------------------------------------------------------------
-- T3. Before correcting a sale: the batch cannot be changed, and
--     an increased quantity must still be available.
-- -------------------------------------------------------------
CREATE TRIGGER trg_sale_before_update
BEFORE UPDATE ON Sale
FOR EACH ROW
BEGIN
    DECLARE v_remaining INT;

    IF NEW.BatchID <> OLD.BatchID THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The batch of an existing sale cannot be changed. Delete the sale and add a new one.';
    END IF;

    SELECT QuantityRemaining INTO v_remaining
      FROM StockBatch WHERE BatchID = NEW.BatchID;

    IF NEW.Quantity - OLD.Quantity > v_remaining THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Update rejected: not enough units in this batch.';
    END IF;
END$$

-- -------------------------------------------------------------
-- T4. After correcting a sale: apply only the difference
-- -------------------------------------------------------------
CREATE TRIGGER trg_sale_after_update
AFTER UPDATE ON Sale
FOR EACH ROW
BEGIN
    UPDATE StockBatch
       SET QuantityRemaining = QuantityRemaining + OLD.Quantity - NEW.Quantity
     WHERE BatchID = NEW.BatchID;
END$$

-- -------------------------------------------------------------
-- T5. After deleting a sale: return the units to the batch
-- -------------------------------------------------------------
CREATE TRIGGER trg_sale_after_delete
AFTER DELETE ON Sale
FOR EACH ROW
BEGIN
    UPDATE StockBatch
       SET QuantityRemaining = QuantityRemaining + OLD.Quantity
     WHERE BatchID = OLD.BatchID;
END$$

-- -------------------------------------------------------------
-- T6. A machine that already has sales cannot change location
--     (keeps location-based sales history correct)
-- -------------------------------------------------------------
CREATE TRIGGER trg_machine_before_update
BEFORE UPDATE ON Machine
FOR EACH ROW
BEGIN
    IF NEW.LocationID <> OLD.LocationID AND EXISTS (
        SELECT 1 FROM Sale s
        JOIN StockBatch b ON b.BatchID = s.BatchID
        WHERE b.MachineID = OLD.MachineID
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This machine already has sales, so its location cannot be changed.';
    END IF;
END$$

-- -------------------------------------------------------------
-- T7. A batch that already has sales cannot move to another
--     machine or product
-- -------------------------------------------------------------
CREATE TRIGGER trg_batch_before_update
BEFORE UPDATE ON StockBatch
FOR EACH ROW
BEGIN
    IF (NEW.MachineID <> OLD.MachineID OR NEW.ProductID <> OLD.ProductID)
       AND EXISTS (SELECT 1 FROM Sale WHERE BatchID = OLD.BatchID) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This batch already has sales, so its machine or product cannot be changed.';
    END IF;
END$$

DELIMITER ;
