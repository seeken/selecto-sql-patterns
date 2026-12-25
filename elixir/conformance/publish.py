#!/usr/bin/env python3
"""Check a language's results and write what the Atlas and its readers use.

    python3 conformance/publish.py results.json

It stops unless compare.py is satisfied, then writes native-patterns.json beside
this folder, which the Atlas reads. The pages under patterns/ at the root of the
repository hold the problems and the source SQL of every language and are not
written here; scripts/update_pages.py puts the examples into them. Besides what
compare.py reads, results.json holds:

    {"label": "TypeScript", "fence": "typescript", "package": "@selecto/typescript",
     "engines": {"postgresql": "18.1"},
     "via": {"J001": "repo", "C002": "engine"},
     "examples": {"J001": "src/patterns/joins/J001-inner-join-delivered-orders.ts"},
     "companion": {"G001": {"sql": "...", "params": []}}}

examples names the source file of all 121 patterns. companion holds the patterns
written with raw SQL, because Selecto has no spatial functions. via says whether
an example uses the query builder of Selecto.Repo ("repo") or the engine of its
session ("engine").
"""

import json
import sys
from pathlib import Path

import compare

REPOSITORY = Path(__file__).resolve().parents[1]
NAMES = ["postgresql", "sqlite", "mysql", "mariadb", "duckdb"]
ID_PREFIXES = ["J", "A", "E", "W", "S", "C", "SO", "F", "P", "JA", "Q", "T", "CA", "G"]


def outputs(pattern_id, results, verdicts, known):
    found = {}
    for database, entries in results["databases"].items():
        entry = entries[pattern_id]
        if entry["status"] == "refused":
            found[database] = {"status": "refused", "reason": entry["reason"]}
            continue
        output = {"status": "generated", "sql": entry["sql"], "params": entry["params"], "row_count": len(entry.get("rows", []))}
        if verdicts[database][pattern_id] == "match":
            found[database] = {**output, "rows": "match"}
        else:
            found[database] = {**output, "rows": "differ", "reason": known[database][pattern_id]["reason"]}
    return found


def companion_outputs(pattern_id, pattern, results):
    refused = {"status": "refused", "reason": pattern["reason"]}
    example = results["companion"][pattern_id]
    return {
        database: {"status": "generated", "sql": example["sql"], "params": example["params"], "rows": "not_run"}
        if database == "postgresql" else refused
        for database in results["databases"]
    }


def main():
    results = json.loads(Path(sys.argv[1]).read_text())
    # Elixir writes the keys of a map in no order.
    results["databases"] = {name: results["databases"][name] for name in NAMES if name in results["databases"]}
    expected = compare.load_expected()
    known_path = REPOSITORY / "known-differences.json"
    known = json.loads(known_path.read_text()) if known_path.exists() else {}
    verdicts = compare.judge(expected, results)
    if not compare.report(verdicts, results, known, expected):
        sys.exit(1)

    patterns = {**expected["patterns"], **expected["excluded"]}
    entries = []
    for pattern_id in sorted(patterns, key=lambda key: (ID_PREFIXES.index(key.rstrip("0123456789")), key)):
        pattern = patterns[pattern_id]
        native = pattern_id in expected["patterns"]
        entries.append({
            "id": pattern_id, "title": pattern["title"], "category": pattern["category"], "page": pattern["page"],
            "api": "native" if native else "companion", "source_path": results["examples"][pattern_id],
            "databases": outputs(pattern_id, results, verdicts, known) if native
            else companion_outputs(pattern_id, pattern, results),
        })
    document = {
        "format": "selecto.native-patterns.v1", "language": results["language"], "package": results["package"],
        "databases": list(results["databases"]), "engines": results["engines"],
        "via": results["via"], "patterns": entries,
    }
    (REPOSITORY / "native-patterns.json").write_text(json.dumps(document, indent=1, ensure_ascii=False) + "\n")
    print(f"wrote {len(entries)} patterns")


if __name__ == "__main__":
    main()
