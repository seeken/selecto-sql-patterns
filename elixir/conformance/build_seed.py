#!/usr/bin/env python3
"""Write the Atlas seed data, one SQL file per database.

Every file holds the same tables and the same rows. Statements end with ";" at
the end of a line and contain no other line that ends with ";", so a runner can
split a file on ";\n".

The rows are chosen so that a wrong query gives wrong rows: ties, NULLs, rows
exactly on a range bound, customers without orders, orders without customers,
and duplicates across sources. Amounts are multiples of 0.25, which SQLite's
REAL storage keeps exactly.
"""

import json
from datetime import datetime, timedelta
from pathlib import Path

OUT = Path(__file__).resolve().parent / "seed"
DATABASES = ["postgresql", "sqlite", "mysql", "mariadb", "duckdb"]
TYPES = {
    #            postgresql       sqlite           mysql            mariadb          duckdb
    "int":      ["integer",       "INTEGER",       "INT",           "INT",           "INTEGER"],
    "text":     ["text",          "TEXT",          "VARCHAR(100)",  "VARCHAR(100)",  "VARCHAR"],
    "money":    ["numeric(10,2)", "DECIMAL(10,2)", "DECIMAL(10,2)", "DECIMAL(10,2)", "DECIMAL(10,2)"],
    "bool":     ["boolean",       "BOOLEAN",       "BOOLEAN",       "BOOLEAN",       "BOOLEAN"],
    "date":     ["date",          "TEXT",          "DATE",          "DATE",          "DATE"],
    "datetime": ["timestamp",     "TEXT",          "DATETIME(6)",   "DATETIME(6)",   "TIMESTAMP"],
    "tags":     ["text[]",        "TEXT",          "JSON",          "JSON",          "VARCHAR[]"],
    "json":     ["jsonb",         "TEXT",          "JSON",          "JSON",          "JSON"],
}

# table: (primary key or None, {column: type})
TABLES = {
    "customers": ("id", {"id": "int", "name": "text", "tier": "text"}),
    # order_id is the key the event tables use for the same row.
    "orders": ("id", {
        "id": "int", "order_id": "int", "order_number": "text", "customer_id": "int", "attendee_id": "int",
        "product_name": "text", "quantity": "int", "status": "text", "total": "money", "inserted_at": "datetime",
    }),
    "order_items": ("id", {"id": "int", "order_id": "int", "sku": "text", "quantity": "int"}),
    "archived_orders": ("id", {"id": "int", "order_number": "text", "total": "money", "inserted_at": "datetime"}),
    "first_order_cohorts": ("customer_id", {"customer_id": "int", "cohort_start": "datetime"}),
    "premium_customers": (None, {"id": "int", "name": "text"}),
    "active_customers": (None, {"id": "int", "name": "text"}),
    "blocked_customers": (None, {"id": "int", "name": "text"}),
    "vendors": ("id", {"id": "int", "name": "text", "tier": "text"}),
    "vendor_contacts": ("id", {"id": "int", "company_name": "text", "segment": "text"}),
    "events": ("event_id", {"event_id": "int", "name": "text", "date": "date"}),
    "attendees": ("attendee_id", {"attendee_id": "int", "event_id": "int", "name": "text", "email": "text"}),
    "products": ("id", {
        "id": "int", "name": "text", "sku": "text", "price": "money", "active": "bool", "tags": "tags", "metadata": "json",
    }),
    "reviews": ("id", {"id": "int", "product_id": "int", "rating": "int"}),
    "employees": ("id", {"id": "int", "first_name": "text", "manager_id": "int", "department": "text", "salary": "money"}),
}
VIEWS = {
    "active_customers_view": "SELECT id AS customer_id, name, tier FROM customers WHERE tier <> 'suspended'",
}


def customers():
    return [
        (1, "Alice", "gold"), (2, "Bob", "silver"), (3, "Cara", "premium"), (4, "Dina", "platinum"),
        (5, "Evan", "standard"), (6, "Fay", "suspended"), (7, "Grace", "gold"),
        (8, "Grace", "premium"),  # two customers with one name
        (9, "Hugo", None), (10, "Iris", "standard"), (11, "Jon", "platinum"),
        (12, "Kim", "premium"),   # no orders
    ]


STATUSES = ["delivered", "processing", "shipped", "delivered", "returned", "processing", "cancelled", "delivered"]
PRODUCTS = ["Keyboard", "Monitor", "Desk lamp", "Notebook", "Webcam", "Headset", "Cable"]


def orders():
    rows = []
    for k in range(1, 97):
        place = k * 37 % 97                                   # unique, unrelated to the id
        status = STATUSES[k % 8]
        customer = None if k % 16 == 0 else k * 5 % 11 + 1    # customer 12 never appears
        total = (k * 53 % 89) * 12.25 + 20
        if status == "returned":
            total = total / 4 - total / 4 % 0.25
        slot = k * 59 % 97
        at = datetime(2023, 12, 18, 9, 15) + timedelta(days=slot // 4 * 4, hours=slot % 4 * 4, minutes=slot % 7 * 5)
        rows.append([60 * k, 9000 + k, f"ORD-{place:04d}", customer, None, PRODUCTS[k % 7], k % 5 + 1, status, total, at])
    by_k = {index + 1: row for index, row in enumerate(rows)}

    def put(k, status=None, total=..., at=None, customer=..., id=None):
        row = by_k[k]
        if status: row[7] = status
        if total is not ...: row[8] = total
        if at: row[9] = datetime.fromisoformat(at)
        if customer is not ...: row[3] = customer
        if id: row[0] = id

    put(5, "processing", 1000)                                # P008: the cursor's total, below its id
    put(40, "delivered", 1000)                                # ... above it
    put(8, total=1000, id=500)                                # ... and the cursor's own row
    put(17, id=1000)                                          # the ids P002 and P003 start from
    put(83, id=5000)
    put(9, "delivered", 1600)
    put(21, "delivered", 2400.5)
    put(22, "processing", 3200.75)                            # above every delivered total
    put(23, "shipped", 100)                                   # on the bounds of the total filters
    put(25, "processing", 500)
    put(26, "shipped", 50)
    put(32, total=268.25)                                     # the highest returned total
    put(31, "cancelled", None)                                # no total
    put(50, customer=99)                                      # a customer that does not exist
    put(10, at="2024-01-01T00:00:00")                         # on the bounds of the time filters
    put(12, at="2024-01-15T00:00:00")
    put(14, at="2024-02-01T00:00:00")
    put(34, "processing", 750.25, customer=6)                 # the suspended customer
    put(36, "processing", 310.5, customer=4)
    put(37, "processing", 825, customer=11)
    for k, attendee in {3: 1, 18: 1, 47: 1, 8: 2, 29: 3, 55: 3, 61: 4, 62: 4, 70: 6}.items():
        by_k[k][4] = attendee                                 # attendee 5 has no orders
    assert len({row[9] for row in rows}) == len(rows), "inserted_at must stay unique"
    return [tuple(row) for row in rows]


def order_items(order_rows):
    item, rows = 0, []
    for row in order_rows:
        if row[4] is None or row[4] == 2:                     # attendee 2's order has no items
            continue
        for n in range(row[1] % 3 + 1):
            item += 1
            rows.append((item, row[1], f"SKU-{(row[1] + n) % 6 + 1}", n + 1))
    return rows


def archived_orders(order_rows):
    rows = [(n, f"ARC-{n:04d}", 40 + n * 12.5, datetime(2023, 11, 2, 8, 30) + timedelta(days=n * 5, minutes=n)) for n in range(1, 26)]
    moved = [order_rows[k - 1] for k in (2, 11, 33, 58, 58)]  # still present in orders; one archived twice
    rows += [(100 + n, row[2], row[8], row[9]) for n, row in enumerate(moved)]
    other = next(row for row in order_rows if row[2] == "ORD-0090")
    rows.append((200, other[2], other[8] + 5, datetime(2023, 10, 30, 12, 0)))  # same number, another total
    return rows


def cohorts(order_rows):
    first = {}
    for row in order_rows:
        if row[3] is not None:
            first[row[3]] = min(first.get(row[3], row[9]), row[9])
    return sorted(first.items())


def products():
    def data(**value):
        return value
    return [
        (1, "Wireless charger", "SKU-1", 49.75, True, ["featured", "electronics"],
         data(warehouse={"zone": "A1"}, stock={"quantity": 12}, price_band="premium")),
        (2, "Cable", "SKU-2", 19.5, True, ["clearance", "electronics"],
         data(warehouse={"zone": "B2"}, stock={"quantity": 3}, price_band="budget")),
        (3, "Stand", "SKU-3", 29.25, False, ["office"], data(stock={"quantity": 0}, price_band="standard")),
        (4, "Chargers, wireless pair", "SKU-4", 89.0, True, ["featured", "clearance", "electronics"],
         data(warehouse={"zone": "A1"}, price_band="premium")),
        (5, "Adapter", "SKU-5", 9.75, False, ["featured", "clearance"],
         data(warehouse={"zone": "A1"}, stock={"quantity": 40}, price_band="budget")),
        (6, "Adapter", "SKU-6", 12.5, True, ["travel"], data(warehouse={"zone": "C3"}, stock={}, price_band="premium")),
        (7, "Wireless mouse", "SKU-7", 24.0, True, [], data(warehouse={"zone": None}, stock={"quantity": None})),
        (8, "Desk", "SKU-8", 199.0, True, None, None),
        (9, "Lamp", "SKU-9", 35.25, True, ["office", "featured"], data(warehouse={}, price_band="standard")),
    ]


def employees():
    rows = [
        (1, "Ellen", None, "Sales", 90000), (2, "Marco", 1, "Sales", 85000), (3, "Priya", None, "Engineering", 120000),
        (4, "Luis", 3, "Engineering", 110000), (5, "Nora", 2, "Sales", 70000),
        (6, "Sam", 4, "Engineering", 95000), (7, "Sam", 4, "Engineering", 95000),  # equal in every selected column
        (8, "Omar", 4, "Engineering", 88000),
    ]
    # Twelve levels under Ellen: a reporting chain limited to ten levels stops inside it.
    manager = 1
    for n in range(12):
        rows.append((20 + n, f"Level{chr(65 + n)}", manager, "Field", 60000 - n * 1000))
        manager = 20 + n
    return rows


def data():
    order_rows = orders()
    return {
        "customers": customers(),
        "orders": order_rows,
        "order_items": order_items(order_rows),
        "archived_orders": archived_orders(order_rows),
        "first_order_cohorts": cohorts(order_rows),
        "premium_customers": [(1, "Alice"), (1, "Alice"), (1, "Alice"), (3, "Cara"), (4, "Dina"), (90, "Zed")],
        "active_customers": [(1, "Alice"), (1, "Alice"), (2, "Bob"), (4, "Dina"), (4, "Dina"), (91, "Yan")],
        "blocked_customers": [(2, "Bob"), (5, "Evan"), (5, "Evan"), (6, "Other")],
        "vendors": [(1, "Acme", "gold"), (2, "Bob", "silver"), (3, "Acme", "gold"), (4, "Cara", "gold")],
        "vendor_contacts": [(1, "Globex", "retail"), (2, "Hugo", None), (3, "Evan", "standard"), (4, "Evan", "retail")],
        "events": [(1000, "Spring summit", "2024-03-20"), (2000, "Autumn summit", "2024-09-18"), (3000, "Workshop", "2024-11-05")],
        "attendees": [
            (1, 1000, "Ann", "ann@example.test"), (2, 1000, "Ben", "ben@example.test"), (3, 1000, "Cat", None),
            (4, 2000, "Dov", "dov@example.test"), (5, 2000, "Eve", "eve@example.test"), (6, 3000, "Flo", "flo@example.test"),
        ],
        "products": products(),
        "reviews": [(1, 1, 5), (2, 1, 4), (3, 1, 4), (4, 2, 3), (5, 5, 2), (6, 4, None), (7, 4, 5)],
        "employees": employees(),
    }


def literal(value, kind, database):
    if value is None:
        return "NULL"
    if kind == "bool":
        return "TRUE" if value else "FALSE"
    if kind == "datetime":
        # SQLite compares these as text, so they need one spelling: ISO 8601 with a "T".
        return f"'{value.isoformat(sep='T' if database == 'sqlite' else ' ')}'"
    if kind == "money":
        return f"{value:.2f}"
    if kind == "tags" and database == "postgresql":
        return "'{" + ",".join(value) + "}'"
    if kind == "tags" and database == "duckdb":
        return "[" + ", ".join(f"'{item}'" for item in value) + "]"
    if kind in {"tags", "json"}:
        return "'" + json.dumps(value) + "'"
    return f"'{value}'" if isinstance(value, str) else str(value)


def statements(database, reverse=False):
    column = DATABASES.index(database)
    rows_by_table = data()
    for view in VIEWS:
        yield f"DROP VIEW IF EXISTS {view}"
    for table, (key, columns) in TABLES.items():
        yield f"DROP TABLE IF EXISTS {table}"
        fields = ",\n  ".join(
            f"{name} {TYPES[kind][column]}" + (" PRIMARY KEY" if name == key else "") for name, kind in columns.items())
        yield f"CREATE TABLE {table} (\n  {fields}\n)"
        rows = rows_by_table[table]
        values = ",\n  ".join(
            "(" + ", ".join(literal(value, kind, database) for value, kind in zip(row, columns.values(), strict=True)) + ")"
            for row in (reversed(rows) if reverse else rows))
        yield f"INSERT INTO {table} ({', '.join(columns)}) VALUES\n  {values}"
    for view, query in VIEWS.items():
        yield f"CREATE VIEW {view} AS {query}"


def script(database, reverse=False):
    return ";\n".join(statements(database, reverse)) + ";\n"


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    for name in DATABASES:
        (OUT / f"{name}.sql").write_text(script(name))
    print(f"wrote {len(DATABASES)} seed files to {OUT}")
