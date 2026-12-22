#!/usr/bin/env python3
"""Run every pattern's source SQL on the PostgreSQL seed and write expected.json.

    ATLAS_PSQL="psql postgres://postgres@127.0.0.1:55871/atlas" python3 build_expected.py [selecto-sql-patterns]

The database is overwritten with the seed, so use a disposable RAM database.
The source SQL comes from the pattern pages. Each query runs on the seed twice,
with the rows loaded in opposite orders. A pattern whose order clause leaves
ties open must be listed in TIES, or the build fails.
"""

import json
import os
import re
import shlex
import subprocess
import sys
from pathlib import Path

import build_seed
import compare

HERE = Path(__file__).resolve().parent
PATTERNS = Path(sys.argv[1] if len(sys.argv) > 1 else HERE.parent / "selecto-sql-patterns") / "patterns"
PSQL = shlex.split(os.environ["ATLAS_PSQL"])

# The geospatial patterns need PostGIS, which no core has.
EXCLUDED = {f"G{n:03d}" for n in range(1, 9)}
PARAMS = {"S005": ["gold"], "S006": ["gold"]}
# Patterns whose ORDER BY leaves ties: the zero-based output columns it orders by.
TIES = {
    "E004": [0, 1], "F002": [2], "F005": [2], "F008": [2], "J003": [3], "J004": [0], "J005": [0], "J012": [0],
    "JA005": [2], "Q006": [0], "S001": [3], "S002": [0], "S003": [2], "S004": [0], "S005": [2], "S006": [2],
    "S007": [2], "S008": [2], "S009": [2], "S010": [2], "F006": [0], "JA001": [0], "JA002": [0], "JA003": [0], "JA004": [0],
    "JA006": [0], "JA007": [0], "JA008": [0], "F007": [0],
}
# The subtotal rows of a rollup are NULL keys, and the pattern's SQL does not say
# where NULLs go: PostgreSQL puts them last, other databases first.
NULLS_ANYWHERE = {"E004"}
# Averages and statistics: databases round them differently.
APPROXIMATE = {
    "A003": [1], "A008": [1], "A010": [2], "E003": [2, 3], "T004": [3], "W005": [2], "W009": [2],
}
# Aggregated lists whose SQL names no order.
UNORDERED_LISTS = {"Q001": [2], "Q004": [2, 3], "Q011": [2]}
KINDS = {
    "integer": "integer", "bigint": "integer", "numeric": "decimal", "double precision": "float", "text": "string",
    "boolean": "boolean", "timestamp without time zone": "datetime", "text[]": "list", "integer[]": "list",
    "json": "json", "jsonb": "json",
}


def psql(sql, *options):
    result = subprocess.run([*PSQL, "-X", "-q", "-At", "-v", "ON_ERROR_STOP=1", *options], input=sql, text=True, capture_output=True)
    if result.returncode:
        raise SystemExit(f"{result.stderr}\n{sql}")
    return result.stdout


def source_patterns():
    for page in sorted(PATTERNS.glob("*/*.md")):
        text = page.read_text()
        heading = re.match(r"# ([A-Z]+\d{3}) (.+)", text)
        if not heading:
            continue
        sections = dict(re.findall(r"^## (.+?)\n(.*?)(?=^## |\Z)", text, re.S | re.M))
        sql = re.search(r"```sql\n(.*?)```", sections["SQL"], re.S).group(1).strip().rstrip(";")
        yield heading[1], {
            "title": heading[2].strip(), "category": page.parent.name, "page": f"patterns/{page.parent.name}/{page.name}",
            "metadata": dict(re.findall(r"^- (.+?): (.+)$", sections["Metadata"], re.M)),
            "problem": sections["Problem"].strip(), "sql": sql,
        }


def bound(sql, params):
    for index, value in enumerate(params, 1):
        sql = sql.replace(f"${index}", "'" + str(value).replace("'", "''") + "'")
    return sql


def columns(sql, approximate):
    described = [line.split("|") for line in psql(sql + " \\gdesc\n").splitlines()]
    result = []
    for index, (name, database_type) in enumerate(described):
        kind = KINDS[re.sub(r"\(.*\)", "", database_type)]
        column = {"name": name, "type": kind}
        if index in approximate:
            column["approximate"] = True
        result.append(column)
    return result


def rows(sql, described):
    names = [f"c{index}" for index in range(len(described))]
    def cell(name, kind):
        if kind == "decimal":
            return f"{name}::text"
        if kind == "datetime":
            return f"to_char({name}, 'YYYY-MM-DD\"T\"HH24:MI:SS')"
        return name
    cells = ", ".join(cell(name, column["type"]) for name, column in zip(names, described))
    output = psql(f"SELECT json_build_array({cells})::text FROM (\n{sql}\n) AS source({', '.join(names)});\n")
    # A JSON value may hold line breaks inside strings only as escapes, so one line is one row.
    return [json.loads(line) for line in output.splitlines()]


def main():
    source = dict(source_patterns())
    assert len(source) == 121
    patterns = {}
    seed = build_seed.script("postgresql")
    for load in (build_seed.script("postgresql", reverse=True), seed):
        psql(load)
        for pattern_id, pattern in source.items():
            if pattern_id in EXCLUDED:
                continue
            params = PARAMS.get(pattern_id, [])
            sql = bound(pattern["sql"], params)
            described = columns(sql, APPROXIMATE.get(pattern_id, []))
            for index in UNORDERED_LISTS.get(pattern_id, []):
                described[index]["unorderedList"] = True
            # The last ORDER BY belongs to the result only when it is outside every parenthesis.
            outer = re.sub(r"\([^()]*\)", "", re.sub(r"\([^()]*\)", "", re.sub(r"\([^()]*\)", "", sql)))
            ordered = bool(re.search(r"\bORDER BY\b", outer))
            order = {"by": "columns", "columns": TIES[pattern_id]} if pattern_id in TIES else {"by": "rows" if ordered else "none"}
            if pattern_id in NULLS_ANYWHERE:
                order["nulls"] = "any"
            entry = {**pattern, "params": params, "columns": described, "order": order, "rows": rows(sql, described)}
            if not entry["rows"]:
                raise SystemExit(f"{pattern_id} has no rows: the seed proves nothing")
            if pattern_id in patterns:
                problem = compare.difference(entry, patterns[pattern_id]["rows"])
                if problem:
                    raise SystemExit(f"{pattern_id} depends on the load order: {problem}")
            patterns[pattern_id] = entry
    document = {
        "format": "selecto.atlas-expected-rows.v1",
        "excluded": {pattern_id: {**source[pattern_id], "reason": "needs PostGIS"} for pattern_id in sorted(EXCLUDED)},
        "patterns": patterns,
    }
    text = json.dumps(document, indent=1, ensure_ascii=False)
    # One row per line keeps the file readable and its diffs small.
    text = re.sub(r"\n    \[((?:[^\"\[\]]|\"(?:[^\"\\]|\\.)*\"|\[[^\[\]]*\])*)\n    \]", lambda m: "\n    [" + re.sub(r"\n\s+", " ", m[1]).strip() + "]", text)
    (HERE / "expected.json").write_text(text + "\n")
    assert json.loads(text) == document
    print(f"wrote expected rows for {len(patterns)} patterns")


if __name__ == "__main__":
    main()
