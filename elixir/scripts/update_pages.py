#!/usr/bin/env python3
"""Put each example into the page of its pattern.

    python3 scripts/update_pages.py [--check]

Replaces the code block under "## Selecto" in every page under patterns/ at the
root of the repository with the file that native-patterns.json names. Nothing
else on a page changes. A page whose problem or source SQL is not the one the
examples are checked against is left alone and named. With --check nothing is
written, and the exit code is 1 when a page is out of date.
"""

import json
import re
import sys
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[1]
REPOSITORY = PROJECT.parent
BLOCK = re.compile(r"(?m)(^## Selecto\n[^`]*```elixir\n)(.*?)(\n```$)", re.S)


def section(text, heading):
    found = re.search(rf"(?m)^## {heading}\n(.*?)(?=^## |\Z)", text, re.S)
    return found.group(1) if found else ""


def same_pattern(text, pattern):
    sql = re.search(r"```sql\n(.*?)```", section(text, "SQL"), re.S)
    return (
        sql is not None
        and sql.group(1).split() == f"{pattern['sql'].rstrip(';')};".split()
        and section(text, "Problem").split() == pattern["problem"].split()
    )


def main():
    check = "--check" in sys.argv[1:]
    expected = json.loads((PROJECT / "conformance" / "expected.json").read_text())
    patterns = {**expected["patterns"], **expected["excluded"]}
    changed, skipped = [], []
    for entry in json.loads((PROJECT / "native-patterns.json").read_text())["patterns"]:
        page = REPOSITORY / entry["page"]
        text = page.read_text()
        if not same_pattern(text, patterns[entry["id"]]):
            skipped.append(entry["id"])
            continue
        example = (PROJECT / entry["source_path"]).read_text().strip()
        updated, count = BLOCK.subn(lambda found: found.group(1) + example + found.group(3), text)
        if count != 1:
            sys.exit(f"{page}: {count} Selecto code blocks, not 1")
        if updated != text:
            changed.append(entry["id"])
            if not check:
                page.write_text(updated)
    print(f"{len(changed)} pages {'out of date' if check else 'updated'}")
    if skipped:
        print(f"left alone, another problem or source SQL: {', '.join(skipped)}")
    if check and changed:
        sys.exit(1)


if __name__ == "__main__":
    main()
