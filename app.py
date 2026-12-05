"""
CS351 - Smart Vending Machine Management System
Deliverable 3 - Part C: User Interface (Flask + MySQL)

Run:  python app.py   then open  http://127.0.0.1:5000
"""
from datetime import datetime, timedelta

import pymysql
from flask import Flask, flash, redirect, render_template, request, url_for

import config

app = Flask(__name__)
app.secret_key = config.SECRET_KEY


# -------------------------------------------------------------
# Database helpers
# -------------------------------------------------------------
def get_connection():
    return pymysql.connect(
        host=config.DB_HOST,
        port=config.DB_PORT,
        user=config.DB_USER,
        password=config.DB_PASSWORD,
        database=config.DB_NAME,
        cursorclass=pymysql.cursors.DictCursor,
        autocommit=False,
    )


def query(sql, params=None):
    """Run a SELECT and return all rows as a list of dicts."""
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            cur.execute(sql, params or ())
            return cur.fetchall()
    finally:
        conn.close()


def execute(sql, params=None):
    """Run INSERT / UPDATE / DELETE inside one transaction."""
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            cur.execute(sql, params or ())
        conn.commit()
    except Exception:
        conn.rollback()      # failed operation leaves no partial data
        raise
    finally:
        conn.close()


def friendly_error(err):
    """Turn MySQL error codes into short messages for the user."""
    code, msg = err.args[0], err.args[1]
    if code == 1451:
        return "Cannot delete or change this record because other records depend on it."
    if code == 1452:
        return "The selected parent record does not exist (for a batch, the product must first be added to that machine in Machine Stock)."
    if code == 1048:
        return "Please fill in all required fields."
    if code == 1062:
        return "Duplicate value: " + msg
    if code in (3819, 4025):      # 3819 = MySQL, 4025 = MariaDB (XAMPP)
        return "Invalid value (check constraint failed): " + msg
    if code == 1644:          # message raised by our triggers
        return msg
    return f"Database error {code}: {msg}"


# -------------------------------------------------------------
# Table settings: one entry per table. The same CRUD pages are
# used for all 9 tables, based on these settings.
#   type: text | int | decimal | date | datetime | choice | fk
# -------------------------------------------------------------
TABLES = {
    "Location": {
        "title": "Locations",
        "pk": ["LocationID"],
        "fields": [
            {"name": "LocationName", "label": "Location name", "type": "text", "max": 100},
            {"name": "Address", "label": "Address", "type": "text", "max": 255},
        ],
        "list_sql": "SELECT LocationID, LocationName, Address FROM Location",
        "search": ["LocationName", "Address"],
        "order": "LocationID",
    },
    "Supplier": {
        "title": "Suppliers",
        "pk": ["SupplierID"],
        "fields": [
            {"name": "SupplierName", "label": "Supplier name", "type": "text", "max": 100},
            {"name": "Phone", "label": "Phone", "type": "text", "max": 20},
            {"name": "Email", "label": "Email", "type": "text", "max": 254, "optional": True},
        ],
        "list_sql": "SELECT SupplierID, SupplierName, Phone, Email FROM Supplier",
        "search": ["SupplierName", "Phone", "Email"],
        "order": "SupplierID",
    },
    "Technician": {
        "title": "Technicians",
        "pk": ["TechnicianID"],
        "fields": [
            {"name": "TechnicianName", "label": "Technician name", "type": "text", "max": 100},
            {"name": "Phone", "label": "Phone", "type": "text", "max": 20},
        ],
        "list_sql": "SELECT TechnicianID, TechnicianName, Phone FROM Technician",
        "search": ["TechnicianName", "Phone"],
        "order": "TechnicianID",
    },
    "Machine": {
        "title": "Machines",
        "pk": ["MachineID"],
        "fields": [
            {"name": "MachineCode", "label": "Machine code", "type": "text", "max": 30},
            {"name": "Status", "label": "Status", "type": "choice",
             "options": ["Active", "Maintenance", "Inactive"], "default": "Active"},
            {"name": "LocationID", "label": "Location", "type": "fk",
             "options_sql": "SELECT LocationID AS id, LocationName AS label FROM Location ORDER BY LocationName"},
        ],
        "list_sql": """SELECT m.MachineID, m.MachineCode, m.Status, l.LocationName AS Location
                       FROM Machine m JOIN Location l ON l.LocationID = m.LocationID""",
        "search": ["m.MachineCode", "m.Status", "l.LocationName"],
        "order": "m.MachineID",
    },
    "Product": {
        "title": "Products",
        "pk": ["ProductID"],
        "fields": [
            {"name": "ProductName", "label": "Product name", "type": "text", "max": 100},
            {"name": "Category", "label": "Category", "type": "text", "max": 50},
            {"name": "CurrentPrice", "label": "Current price (SAR)", "type": "decimal", "min": "0.01"},
            {"name": "Calories", "label": "Calories", "type": "int", "min": 0},
            {"name": "SupplierID", "label": "Supplier", "type": "fk",
             "options_sql": "SELECT SupplierID AS id, SupplierName AS label FROM Supplier ORDER BY SupplierName"},
        ],
        "list_sql": """SELECT p.ProductID, p.ProductName, p.Category, p.CurrentPrice,
                              p.Calories, s.SupplierName AS Supplier
                       FROM Product p JOIN Supplier s ON s.SupplierID = p.SupplierID""",
        "search": ["p.ProductName", "p.Category", "s.SupplierName"],
        "order": "p.ProductID",
    },
    "MachineStock": {
        "title": "Machine Stock",
        "pk": ["MachineID", "ProductID"],
        "pk_is_input": True,        # composite key typed by the user
        "fields": [
            {"name": "MachineID", "label": "Machine", "type": "fk",
             "options_sql": "SELECT MachineID AS id, MachineCode AS label FROM Machine ORDER BY MachineCode"},
            {"name": "ProductID", "label": "Product", "type": "fk",
             "options_sql": "SELECT ProductID AS id, ProductName AS label FROM Product ORDER BY ProductName"},
            {"name": "MinimumStockLevel", "label": "Minimum stock level", "type": "int",
             "min": 0, "default": 5},
        ],
        "list_sql": """SELECT ss.MachineID, ss.ProductID, ss.MachineCode AS Machine,
                              ss.ProductName AS Product, ss.MinimumStockLevel,
                              ss.SellableQty AS SellableStock
                       FROM vw_SellableStock ss""",
        "search": ["ss.MachineCode", "ss.ProductName"],
        "order": "ss.MachineCode, ss.ProductName",
        "hide": ["MachineID", "ProductID"],
    },
    "StockBatch": {
        "title": "Stock Batches",
        "pk": ["BatchID"],
        "fields": [
            {"name": "MachineID", "label": "Machine", "type": "fk",
             "options_sql": "SELECT MachineID AS id, MachineCode AS label FROM Machine ORDER BY MachineCode"},
            {"name": "ProductID", "label": "Product", "type": "fk",
             "options_sql": "SELECT ProductID AS id, ProductName AS label FROM Product ORDER BY ProductName"},
            {"name": "LoadedDate", "label": "Loaded date", "type": "date"},
            {"name": "ExpiryDate", "label": "Expiry date", "type": "date"},
            {"name": "QuantityRemaining", "label": "Quantity remaining", "type": "int", "min": 0},
        ],
        "list_sql": """SELECT b.BatchID, m.MachineCode AS Machine, p.ProductName AS Product,
                              b.LoadedDate, b.ExpiryDate, b.QuantityRemaining
                       FROM StockBatch b
                       JOIN Machine m ON m.MachineID = b.MachineID
                       JOIN Product p ON p.ProductID = b.ProductID""",
        "search": ["m.MachineCode", "p.ProductName"],
        "date_col": "b.ExpiryDate",
        "order": "b.BatchID DESC",
    },
    "Sale": {
        "title": "Sales",
        "pk": ["SaleID"],
        "fields": [
            {"name": "BatchID", "label": "Batch", "type": "fk", "lock_on_edit": True,
             "options_sql": """SELECT b.BatchID AS id,
                                      CONCAT('#', b.BatchID, '  ', m.MachineCode, ' - ', p.ProductName,
                                             '  (', b.QuantityRemaining, ' left, expires ', b.ExpiryDate, ')') AS label
                               FROM StockBatch b
                               JOIN Machine m ON m.MachineID = b.MachineID
                               JOIN Product p ON p.ProductID = b.ProductID
                               ORDER BY m.MachineCode, p.ProductName, b.ExpiryDate"""},
            {"name": "SaleDateTime", "label": "Date and time", "type": "datetime", "default": "now"},
            {"name": "Quantity", "label": "Quantity", "type": "int", "min": 1, "default": 1},
            {"name": "UnitPriceAtSale", "label": "Unit price (leave empty = current price)",
             "type": "decimal", "min": "0.01", "optional": True},
            {"name": "PaymentMethod", "label": "Payment method", "type": "choice",
             "options": ["Cash", "Card"]},
        ],
        "list_sql": """SELECT SaleID, SaleDateTime, MachineCode AS Machine, ProductName AS Product,
                              Quantity, UnitPriceAtSale, SaleValue, PaymentMethod
                       FROM vw_SalesDetails""",
        "search": ["MachineCode", "ProductName", "PaymentMethod"],
        "date_col": "SaleDateTime",
        "order": "SaleDateTime DESC",
    },
    "Visit": {
        "title": "Visits",
        "pk": ["VisitID"],
        "fields": [
            {"name": "MachineID", "label": "Machine", "type": "fk",
             "options_sql": "SELECT MachineID AS id, MachineCode AS label FROM Machine ORDER BY MachineCode"},
            {"name": "TechnicianID", "label": "Technician", "type": "fk",
             "options_sql": "SELECT TechnicianID AS id, TechnicianName AS label FROM Technician ORDER BY TechnicianName"},
            {"name": "VisitDateTime", "label": "Date and time", "type": "datetime", "default": "now"},
            {"name": "VisitType", "label": "Visit type", "type": "choice",
             "options": ["Refill", "Maintenance"]},
            {"name": "Notes", "label": "Notes", "type": "textarea", "max": 500, "optional": True},
        ],
        "list_sql": """SELECT VisitID, VisitDateTime, VisitType, MachineCode AS Machine,
                              TechnicianName AS Technician, Notes
                       FROM vw_VisitHistory""",
        "search": ["MachineCode", "TechnicianName", "VisitType", "Notes"],
        "date_col": "VisitDateTime",
        "order": "VisitDateTime DESC",
    },
}


def get_table(name):
    if name not in TABLES:
        return None
    return TABLES[name]


def load_options(table):
    """Fill drop-down lists for foreign-key fields."""
    options = {}
    for f in table["fields"]:
        if f["type"] == "fk":
            options[f["name"]] = query(f["options_sql"])
    return options


def read_form(table, editing):
    """Read the submitted form and return {column: value}."""
    values = {}
    for f in table["fields"]:
        if editing and (f.get("lock_on_edit") or f["name"] in table["pk"]):
            continue                       # these columns are not changed on edit
        raw = request.form.get(f["name"], "").strip()
        if raw == "":
            values[f["name"]] = None       # NULL (only allowed for optional fields)
        elif f["type"] == "datetime":
            values[f["name"]] = raw.replace("T", " ")
        else:
            values[f["name"]] = raw
    return values


def pk_from_args(table):
    return {k: request.args.get(k) for k in table["pk"]}


# -------------------------------------------------------------
# Pages
# -------------------------------------------------------------
@app.context_processor
def inject_tables():
    return {"TABLES": TABLES}


@app.route("/")
def dashboard():
    counts = query("""
        SELECT (SELECT COUNT(*) FROM Machine WHERE Status = 'Active') AS active_machines,
               (SELECT COUNT(*) FROM Machine)                         AS machines,
               (SELECT COUNT(*) FROM Product)                         AS products,
               (SELECT COALESCE(SUM(Quantity * UnitPriceAtSale), 0) FROM Sale
                 WHERE SaleDateTime >= CURDATE() - INTERVAL 7 DAY)    AS revenue_7d,
               (SELECT COUNT(*) FROM vw_LowStockAlerts)               AS low_stock,
               (SELECT COUNT(*) FROM vw_ExpiryAlerts)                 AS expiry
    """)[0]
    low_stock = query("SELECT * FROM vw_LowStockAlerts ORDER BY SellableQty")
    expiry = query("SELECT * FROM vw_ExpiryAlerts ORDER BY DaysLeft")
    machines = query("SELECT * FROM vw_MachineSalesSummary ORDER BY Revenue DESC")
    return render_template("dashboard.html", counts=counts, low_stock=low_stock,
                           expiry=expiry, machines=machines)


@app.route("/t/<name>")
def list_rows(name):
    table = get_table(name)
    if table is None:
        return "Unknown table", 404

    sql = table["list_sql"]
    where, params = [], []

    search = request.args.get("q", "").strip()
    if search:
        cols = ", ".join(table["search"])
        where.append(f"CONCAT_WS(' ', {cols}) LIKE %s")
        params.append(f"%{search}%")

    date_from = request.args.get("from", "")
    date_to = request.args.get("to", "")
    if table.get("date_col"):
        if date_from:
            where.append(f"DATE({table['date_col']}) >= %s")
            params.append(date_from)
        if date_to:
            where.append(f"DATE({table['date_col']}) <= %s")
            params.append(date_to)

    if where:
        sql += " WHERE " + " AND ".join(where)
    sql += " ORDER BY " + table["order"]

    rows = query(sql, params)
    columns = list(rows[0].keys()) if rows else []
    hidden = table.get("hide", [])
    return render_template("list.html", name=name, table=table, rows=rows,
                           columns=[c for c in columns if c not in hidden],
                           search=search, date_from=date_from, date_to=date_to)


@app.route("/t/<name>/add", methods=["GET", "POST"])
def add_row(name):
    table = get_table(name)
    if table is None:
        return "Unknown table", 404

    if request.method == "POST":
        values = read_form(table, editing=False)
        # Sale with no price entered: use the product's current price
        if name == "Sale" and values.get("UnitPriceAtSale") is None and values.get("BatchID"):
            price = query("""SELECT p.CurrentPrice FROM StockBatch b
                             JOIN Product p ON p.ProductID = b.ProductID
                             WHERE b.BatchID = %s""", [values["BatchID"]])
            if price:
                values["UnitPriceAtSale"] = price[0]["CurrentPrice"]
        cols = ", ".join(values.keys())
        marks = ", ".join(["%s"] * len(values))
        try:
            execute(f"INSERT INTO {name} ({cols}) VALUES ({marks})", list(values.values()))
            flash("Record added successfully.", "ok")
            return redirect(url_for("list_rows", name=name))
        except pymysql.MySQLError as e:
            flash(friendly_error(e), "error")
            current = request.form
    else:
        # fill default values (same defaults as the database)
        current = {}
        for f in table["fields"]:
            if f.get("default") == "now":
                current[f["name"]] = datetime.now().strftime("%Y-%m-%dT%H:%M")
            elif "default" in f:
                current[f["name"]] = f["default"]

    return render_template("form.html", name=name, table=table, current=current,
                           options=load_options(table), editing=False)


@app.route("/t/<name>/edit", methods=["GET", "POST"])
def edit_row(name):
    table = get_table(name)
    if table is None:
        return "Unknown table", 404
    pk = pk_from_args(table)
    pk_where = " AND ".join(f"{k} = %s" for k in pk)

    if request.method == "POST":
        values = read_form(table, editing=True)
        sets = ", ".join(f"{c} = %s" for c in values)
        try:
            execute(f"UPDATE {name} SET {sets} WHERE {pk_where}",
                    list(values.values()) + list(pk.values()))
            flash("Record updated successfully.", "ok")
            return redirect(url_for("list_rows", name=name))
        except pymysql.MySQLError as e:
            flash(friendly_error(e), "error")

    rows = query(f"SELECT * FROM {name} WHERE {pk_where}", list(pk.values()))
    if not rows:
        flash("Record not found.", "error")
        return redirect(url_for("list_rows", name=name))

    current = {}
    for k, v in rows[0].items():
        if isinstance(v, datetime):
            current[k] = v.strftime("%Y-%m-%dT%H:%M")
        else:
            current[k] = "" if v is None else v
    if request.method == "POST":      # keep what the user typed after an error
        current.update({k: v for k, v in request.form.items()})

    return render_template("form.html", name=name, table=table, current=current,
                           options=load_options(table), editing=True, pk=pk)


@app.route("/t/<name>/delete", methods=["POST"])
def delete_row(name):
    table = get_table(name)
    if table is None:
        return "Unknown table", 404
    pk = {k: request.form.get(k) for k in table["pk"]}
    pk_where = " AND ".join(f"{k} = %s" for k in pk)
    try:
        execute(f"DELETE FROM {name} WHERE {pk_where}", list(pk.values()))
        flash("Record deleted.", "ok")
    except pymysql.MySQLError as e:
        flash(friendly_error(e), "error")
    return redirect(url_for("list_rows", name=name))


# -------------------------------------------------------------
# Reports page (FR9)
# -------------------------------------------------------------
REPORTS = {
    "location": ("Total sales per location", """
        SELECT LocationName, COUNT(*) AS NumberOfSales, SUM(Quantity) AS UnitsSold,
               SUM(SaleValue) AS Revenue
        FROM vw_SalesDetails
        WHERE DATE(SaleDateTime) BETWEEN %s AND %s
        GROUP BY LocationName ORDER BY Revenue DESC"""),
    "machine": ("Total sales per machine", """
        SELECT MachineCode, LocationName, COUNT(*) AS NumberOfSales,
               SUM(Quantity) AS UnitsSold, SUM(SaleValue) AS Revenue
        FROM vw_SalesDetails
        WHERE DATE(SaleDateTime) BETWEEN %s AND %s
        GROUP BY MachineCode, LocationName ORDER BY Revenue DESC"""),
    "best": ("Best-selling products", """
        SELECT ProductName, SUM(Quantity) AS UnitsSold, SUM(SaleValue) AS Revenue
        FROM vw_SalesDetails
        WHERE DATE(SaleDateTime) BETWEEN %s AND %s
        GROUP BY ProductID, ProductName ORDER BY UnitsSold DESC LIMIT 5"""),
    "worst": ("Worst-selling products (including not sold)", """
        SELECT p.ProductName, COALESCE(SUM(s.Quantity), 0) AS UnitsSold
        FROM Product p
        LEFT JOIN StockBatch b ON b.ProductID = p.ProductID
        LEFT JOIN Sale s ON s.BatchID = b.BatchID
                        AND DATE(s.SaleDateTime) BETWEEN %s AND %s
        GROUP BY p.ProductID, p.ProductName ORDER BY UnitsSold ASC LIMIT 5"""),
    "nosales": ("Machines with no sales in the period", """
        SELECT m.MachineCode, m.Status, l.LocationName
        FROM Machine m JOIN Location l ON l.LocationID = m.LocationID
        WHERE NOT EXISTS (
            SELECT 1 FROM Sale s JOIN StockBatch b ON b.BatchID = s.BatchID
            WHERE b.MachineID = m.MachineID
              AND DATE(s.SaleDateTime) BETWEEN %s AND %s)"""),
    "payment": ("Sales by payment method", """
        SELECT PaymentMethod, COUNT(*) AS NumberOfSales, SUM(SaleValue) AS Revenue
        FROM vw_SalesDetails
        WHERE DATE(SaleDateTime) BETWEEN %s AND %s
        GROUP BY PaymentMethod"""),
}


@app.route("/reports")
def reports():
    key = request.args.get("r", "location")
    if key not in REPORTS:
        key = "location"
    date_from = request.args.get("from") or (datetime.now() - timedelta(days=30)).strftime("%Y-%m-%d")
    date_to = request.args.get("to") or datetime.now().strftime("%Y-%m-%d")
    title, sql = REPORTS[key]
    rows = query(sql, (date_from, date_to))
    columns = list(rows[0].keys()) if rows else []
    return render_template("reports.html", reports=REPORTS, key=key, title=title,
                           rows=rows, columns=columns, date_from=date_from, date_to=date_to)


if __name__ == "__main__":
    app.run(debug=True)
