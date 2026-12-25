#!/usr/bin/env python3
"""Compare the rows a language returned with the rows of each pattern's source SQL.

    python3 compare.py results.json [known-differences.json]

results.json, written by the language under test:

    {"language": "typescript",
     "databases": {"postgresql": {"J001": {"status": "ok", "sql": "...", "params": [...], "rows": [[...], ...]},
                                  "G001": {"status": "refused", "reason": "..."}}}}

Encode integers and floats as JSON numbers, decimals as strings, dates and times
as ISO text, and lists and JSON values as JSON. See ATLAS-NATIVE.md for what
counts as equal. known-differences.json holds reported runtime bugs:

    {"duckdb": {"P006": {"reason": "why its rows differ", "rows": "sha256:..."}}}

rows is the digest of the rows that the bug gives, so that it hides no other
fault of the pattern. This program prints it: check the rows, then write it down.

Exits 1 when a pattern fails or differs and is not known, when a known
difference gives other rows, and when it has gone, so that the file cannot go
stale.
"""

import hashlib
import json
import sys
from collections import Counter
from datetime import datetime
from decimal import Decimal
from pathlib import Path

TOLERANCE = Decimal("1e-9")
PATTERN_COUNT = 113


def value(cell, column):
    """One comparable text for a cell, whatever the driver's spelling was."""
    kind = column["type"]
    if cell is None:
        # A related list is empty where SQL's aggregate over no rows is NULL.
        return "[]" if column.get("unorderedList") else "NULL"
    if kind in {"integer", "decimal", "float"}:
        if isinstance(cell, bool):
            raise ValueError(f"{cell!r} is not a number")
        number = Decimal(str(cell))
        return number if column.get("approximate") else format(number.normalize() + 0, "f")
    if kind == "boolean":
        if cell not in (True, False, 0, 1):
            raise ValueError(f"{cell!r} is not a boolean")
        return str(bool(cell))
    if kind == "datetime":
        moment = datetime.fromisoformat(str(cell))
        if moment.tzinfo is not None:
            raise ValueError(f"{cell!r} has a time zone")
        return moment.isoformat()
    if kind in {"list", "json"}:
        if isinstance(cell, str):
            raise ValueError("a list or JSON value must be decoded, not text")
        return canonical(cell, column.get("unorderedList", False))
    if not isinstance(cell, str):
        raise ValueError(f"{cell!r} is not text")
    return cell


def canonical(item, unordered):
    if isinstance(item, list):
        items = [canonical(child, unordered) for child in item]
        return "[" + ",".join(sorted(items) if unordered else items) + "]"
    if isinstance(item, dict):
        return "{" + ",".join(f"{json.dumps(key)}:{canonical(item[key], unordered)}" for key in sorted(item)) + "}"
    return json.dumps(item, ensure_ascii=False)


def same(left, right):
    for a, b in zip(left, right, strict=True):
        if isinstance(a, Decimal) and isinstance(b, Decimal):
            if abs(a - b) > TOLERANCE * max(1, abs(a), abs(b)):
                return False
        elif a != b:
            return False
    return True


def sort_key(row):
    """Exact cells first, so rounding cannot pair the wrong rows."""
    exact = [str(cell) for cell in row if not isinstance(cell, Decimal)]
    return exact, [cell for cell in row if isinstance(cell, Decimal)]


def difference(expected, rows):
    """None when the rows match, else one sentence."""
    columns = expected["columns"]
    for row in rows:
        if len(row) != len(columns):
            return f"a row has {len(row)} columns, not {len(columns)}"
    try:
        want = [[value(cell, column) for cell, column in zip(row, columns)] for row in expected["rows"]]
        have = [[value(cell, column) for cell, column in zip(row, columns)] for row in rows]
    except (ValueError, ArithmeticError) as error:
        return str(error)
    if len(want) != len(have):
        return f"{len(have)} rows, not {len(want)}"
    order = expected["order"]
    if order["by"] == "columns":
        keys = [[row[position] for position in order["columns"]] for row in want]
        found = [[row[position] for position in order["columns"]] for row in have]
        if order.get("nulls") == "any" and found and "NULL" in found[0]:
            keys.sort(key=lambda row: [(cell != "NULL", cell) for cell in row])
        for index, (a, b) in enumerate(zip(keys, found)):
            if not same(a, b):
                return f"row {index + 1} is ordered wrongly: {b}, not {a}"
    if order["by"] != "rows":
        want, have = sorted(want, key=sort_key), sorted(have, key=sort_key)
    for index, (a, b) in enumerate(zip(want, have)):
        if not same(a, b):
            return f"row {index + 1} is {[str(cell) for cell in b]}, not {[str(cell) for cell in a]}"
    return None


def digest(expected, rows):
    """The digest of rows that differ, in as much order as the pattern has."""
    def cell_text(cell, column):
        try:
            found = value(cell, column)
        except (ValueError, ArithmeticError):
            return ["as returned", cell]
        return f"{found:.8e}" if isinstance(found, Decimal) else found

    columns = expected["columns"]
    found = [
        [cell_text(cell, column) for cell, column in zip(row, columns)] if len(row) == len(columns) else row
        for row in rows
    ]
    order = expected["order"]
    keys = []
    if order["by"] == "columns":
        keys = [[row[position] for position in order["columns"] if position < len(row)] for row in found]
    if order["by"] != "rows":
        found = sorted(found, key=lambda row: json.dumps(row, sort_keys=True))
    text = json.dumps([keys, found], sort_keys=True)
    return "sha256:" + hashlib.sha256(text.encode()).hexdigest()


def judge(expected, results):
    """{database: {pattern: "match" | "refused" | "<difference>"}}"""
    verdicts = {}
    for database, found in results["databases"].items():
        verdicts[database] = {}
        for pattern_id, pattern in expected["patterns"].items():
            entry = found.get(pattern_id)
            if entry is None:
                verdict = "missing"
            elif entry["status"] == "refused":
                verdict = "refused" if entry.get("reason") else "refused without a reason"
            elif entry["status"] == "ok":
                verdict = difference(pattern, entry["rows"]) or "match"
            else:
                verdict = f"{entry['status']}: {entry.get('reason', '')}"
            verdicts[database][pattern_id] = verdict
    return verdicts


def load_expected():
    expected = json.loads((Path(__file__).resolve().parent / "expected.json").read_text())
    assert len(expected["patterns"]) == PATTERN_COUNT
    return expected


def report(verdicts, results, known, expected):
    """Print every verdict that is not a match and return whether all is well."""
    well = True
    for database, found in verdicts.items():
        counts = Counter(verdict if verdict in {"match", "refused"} else "other" for verdict in found.values())
        print(f"{database}: {counts['match']} match, {counts['refused']} refused, {counts['other']} differ or fail")
        for pattern_id, verdict in found.items():
            entry = known.get(database, {}).get(pattern_id)
            if entry and verdict in {"match", "refused"}:
                well = False
                print(f"  {pattern_id} is listed as a known difference but is now: {verdict}")
            elif verdict == "refused":
                print(f"  {pattern_id} refused: {results['databases'][database][pattern_id]['reason']}")
            elif verdict != "match":
                result = results["databases"][database].get(pattern_id, {})
                rows = digest(expected["patterns"][pattern_id], result["rows"]) if result.get("status") == "ok" else None
                excused = bool(rows and isinstance(entry, dict) and entry.get("reason") and entry.get("rows") == rows)
                well = well and excused
                print(f"  {pattern_id} {'KNOWN DIFFERENCE' if excused else 'WRONG'}: {verdict}")
                if rows and entry and not excused:
                    print(f"    listed as a known difference, but not with these rows: {rows}")
    return well


def main():
    results = json.loads(Path(sys.argv[1]).read_text())
    known = json.loads(Path(sys.argv[2]).read_text()) if len(sys.argv) > 2 else {}
    expected = load_expected()
    sys.exit(0 if report(judge(expected, results), results, known, expected) else 1)


if __name__ == "__main__":
    main()
