-- =============================================================
-- CS351 - Smart Vending Machine Management System
-- Deliverable 3 - Part A: Database Creation (DDL)
-- DBMS: MySQL 8.0
-- Run order: 01_create_tables -> 02_triggers -> 03_insert_data
--            -> 04_views -> 05_queries
-- =============================================================

DROP DATABASE IF EXISTS vending_db;
CREATE DATABASE vending_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE vending_db;

-- -------------------------------------------------------------
-- 1) Location: an installation site
-- -------------------------------------------------------------
CREATE TABLE Location (
    LocationID    INT           NOT NULL AUTO_INCREMENT,
    LocationName  VARCHAR(100)  NOT NULL,
    Address       VARCHAR(255)  NOT NULL,
    CONSTRAINT pk_location PRIMARY KEY (LocationID)
);

-- -------------------------------------------------------------
-- 2) Supplier: company that supplies products
-- -------------------------------------------------------------
CREATE TABLE Supplier (
    SupplierID    INT           NOT NULL AUTO_INCREMENT,
    SupplierName  VARCHAR(100)  NOT NULL,
    Phone         VARCHAR(20)   NOT NULL,
    Email         VARCHAR(254)  NULL,          -- optional
    CONSTRAINT pk_supplier PRIMARY KEY (SupplierID)
);

-- -------------------------------------------------------------
-- 3) Technician: staff member who performs visits
-- -------------------------------------------------------------
CREATE TABLE Technician (
    TechnicianID    INT           NOT NULL AUTO_INCREMENT,
    TechnicianName  VARCHAR(100)  NOT NULL,
    Phone           VARCHAR(20)   NOT NULL,
    CONSTRAINT pk_technician PRIMARY KEY (TechnicianID)
);

-- -------------------------------------------------------------
-- 4) Machine: a vending machine installed in one location
-- -------------------------------------------------------------
CREATE TABLE Machine (
    MachineID    INT          NOT NULL AUTO_INCREMENT,
    MachineCode  VARCHAR(30)  NOT NULL,
    Status       VARCHAR(20)  NOT NULL DEFAULT 'Active',
    LocationID   INT          NOT NULL,
    CONSTRAINT pk_machine        PRIMARY KEY (MachineID),
    CONSTRAINT uq_machine_code   UNIQUE (MachineCode),
    CONSTRAINT chk_machine_status CHECK (Status IN ('Active', 'Maintenance', 'Inactive')),
    CONSTRAINT fk_machine_location FOREIGN KEY (LocationID)
        REFERENCES Location (LocationID)
        ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- -------------------------------------------------------------
-- 5) Product: an item sold in machines (price in SAR)
-- -------------------------------------------------------------
CREATE TABLE Product (
    ProductID     INT            NOT NULL AUTO_INCREMENT,
    ProductName   VARCHAR(100)   NOT NULL,
    Category      VARCHAR(50)    NOT NULL,
    CurrentPrice  DECIMAL(10,2)  NOT NULL,
    Calories      INT            NOT NULL,
    SupplierID    INT            NOT NULL,
    CONSTRAINT pk_product          PRIMARY KEY (ProductID),
    CONSTRAINT chk_product_price   CHECK (CurrentPrice > 0),
    CONSTRAINT chk_product_cal     CHECK (Calories >= 0),
    CONSTRAINT fk_product_supplier FOREIGN KEY (SupplierID)
        REFERENCES Supplier (SupplierID)
        ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- -------------------------------------------------------------
-- 6) MachineStock: which product is offered in which machine
--    (resolves the M:N relationship Machine <-> Product)
-- -------------------------------------------------------------
CREATE TABLE MachineStock (
    MachineID          INT  NOT NULL,
    ProductID          INT  NOT NULL,
    MinimumStockLevel  INT  NOT NULL DEFAULT 5,
    CONSTRAINT pk_machinestock   PRIMARY KEY (MachineID, ProductID),
    CONSTRAINT chk_min_level     CHECK (MinimumStockLevel >= 0),
    CONSTRAINT fk_ms_machine FOREIGN KEY (MachineID)
        REFERENCES Machine (MachineID)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_ms_product FOREIGN KEY (ProductID)
        REFERENCES Product (ProductID)
        ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- -------------------------------------------------------------
-- 7) StockBatch: one loaded batch of a product in a machine
-- -------------------------------------------------------------
CREATE TABLE StockBatch (
    BatchID            INT   NOT NULL AUTO_INCREMENT,
    MachineID          INT   NOT NULL,
    ProductID          INT   NOT NULL,
    LoadedDate         DATE  NOT NULL,
    ExpiryDate         DATE  NOT NULL,
    QuantityRemaining  INT   NOT NULL,
    CONSTRAINT pk_stockbatch    PRIMARY KEY (BatchID),
    CONSTRAINT chk_batch_qty    CHECK (QuantityRemaining >= 0),
    CONSTRAINT chk_batch_dates  CHECK (ExpiryDate >= LoadedDate),
    -- one composite FK: the product must be assigned to that machine
    CONSTRAINT fk_batch_machinestock FOREIGN KEY (MachineID, ProductID)
        REFERENCES MachineStock (MachineID, ProductID)
        ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- -------------------------------------------------------------
-- 8) Sale: sale of a quantity from one batch
-- -------------------------------------------------------------
CREATE TABLE Sale (
    SaleID           INT            NOT NULL AUTO_INCREMENT,
    BatchID          INT            NOT NULL,
    SaleDateTime     TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Quantity         INT            NOT NULL DEFAULT 1,
    UnitPriceAtSale  DECIMAL(10,2)  NOT NULL,
    PaymentMethod    VARCHAR(10)    NOT NULL,
    CONSTRAINT pk_sale          PRIMARY KEY (SaleID),
    CONSTRAINT chk_sale_qty     CHECK (Quantity > 0),
    CONSTRAINT chk_sale_price   CHECK (UnitPriceAtSale > 0),
    CONSTRAINT chk_sale_payment CHECK (PaymentMethod IN ('Cash', 'Card')),
    CONSTRAINT fk_sale_batch FOREIGN KEY (BatchID)
        REFERENCES StockBatch (BatchID)
        ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- -------------------------------------------------------------
-- 9) Visit: refill or maintenance visit to a machine
-- -------------------------------------------------------------
CREATE TABLE Visit (
    VisitID        INT           NOT NULL AUTO_INCREMENT,
    MachineID      INT           NOT NULL,
    TechnicianID   INT           NOT NULL,
    VisitDateTime  TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    VisitType      VARCHAR(15)   NOT NULL,
    Notes          VARCHAR(500)  NULL,          -- optional
    CONSTRAINT pk_visit       PRIMARY KEY (VisitID),
    CONSTRAINT chk_visit_type CHECK (VisitType IN ('Refill', 'Maintenance')),
    CONSTRAINT fk_visit_machine FOREIGN KEY (MachineID)
        REFERENCES Machine (MachineID)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_visit_technician FOREIGN KEY (TechnicianID)
        REFERENCES Technician (TechnicianID)
        ON DELETE RESTRICT ON UPDATE RESTRICT
);
