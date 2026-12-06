# Smart Vending Machine Management System - CS351 Deliverable 3

## Live demo

**Open the system in your browser, no installation needed:**
https://alfulm12-create.github.io/cs351-smart-vending/

The demo runs fully in the browser (SQLite) with the same tables, constraints,
triggers, views, sample data and all 49 queries. The submitted version is the
Flask + MySQL code in this repository.

MySQL 8 database + Flask web interface.

## Folder contents

```
sql/01_create_tables.sql   DDL: 9 tables, PK, FK, NOT NULL, UNIQUE, CHECK, DEFAULT
sql/02_triggers.sql        7 triggers (sale checks, automatic stock update, history rules)
sql/03_insert_data.sql     Sample data (dates are relative to today)
sql/04_views.sql           6 views (sales details, sellable stock, alerts, summaries)
sql/05_queries.sql         49 queries: 5+ per table, 2+ aggregates per table
app.py                     Flask application (add / view / edit / delete for all tables)
config.py                  MySQL connection settings
templates/, static/        HTML pages and CSS
docs/index.html            The live demo page (GitHub Pages)
```

## Quick start on Windows with XAMPP

1. Open the XAMPP Control Panel and click **Start** next to MySQL.
2. Double-click `setup_database.bat` (creates vending_db; run it again any time to reset the data).
3. Double-click `run_app.bat` (installs Flask/PyMySQL the first time, then opens http://127.0.0.1:5000).

XAMPP's MySQL is MariaDB; all scripts were tested on both MySQL 8 and MariaDB.

## How to run (any MySQL)

1. **Create the database** (MySQL 8.0.16 or newer). Run the SQL files **in order**:
   - MySQL Workbench: File > Open SQL Script > run each file (lightning icon), 01 to 05.
   - Or command line:
     ```
     mysql -u root -p < sql/01_create_tables.sql
     mysql -u root -p < sql/02_triggers.sql
     mysql -u root -p < sql/03_insert_data.sql
     mysql -u root -p < sql/04_views.sql
     mysql -u root -p vending_db < sql/05_queries.sql
     ```
   Running 01 again resets the whole database.

2. **Set your MySQL password** in `config.py` (`DB_PASSWORD`).

3. **Install Python packages**:
   ```
   pip install -r requirements.txt
   ```

4. **Start the interface**:
   ```
   python app.py
   ```
   Open http://127.0.0.1:5000

## Things to show in the demo

- **Dashboard**: low-stock and expiry alerts come from views V3 and V4.
- **Add a sale**: stock of the batch decreases automatically (trigger T2).
  Leave the price empty and the current product price is used (trigger T1).
- **Sale on machine VM-AIR-01** (Maintenance): rejected by trigger T1.
- **Delete a sale**: the units return to the batch (trigger T5).
- **Delete "UPM Main Building"**: rejected, because machines use it (FK RESTRICT).
- **Add a batch for a product not assigned to that machine**: rejected by the composite FK.
- **Change the location of VM-UPM-01**: rejected, it already has sales (trigger T6).
- **Reports page**: sales per location / machine, best and worst products,
  machines with no sales, filtered by a date range.
