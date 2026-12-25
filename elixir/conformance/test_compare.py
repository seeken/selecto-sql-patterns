#!/usr/bin/env python3
"""A known difference excuses the rows that were recorded, and no others."""

import contextlib
import io
import unittest

import compare


class KnownDifference(unittest.TestCase):
    def well(self, order, rows, known, status="ok"):
        columns = [{"name": "id", "type": "integer"}, {"name": "total", "type": "float", "approximate": True}]
        expected = {"patterns": {"X001": {"columns": columns, "order": order, "rows": [[1, 1.5], [2, None]]}}}
        results = {"databases": {"duckdb": {"X001": {"status": status, "reason": "no such feature", "rows": rows}}}}
        self.digest = compare.digest(expected["patterns"]["X001"], rows)
        self.output = io.StringIO()
        with contextlib.redirect_stdout(self.output):
            return compare.report(compare.judge(expected, results), results, {"duckdb": {"X001": known}} if known else {},
                                  expected)

    def entry(self, order, rows):
        self.well(order, rows, None)
        return {"reason": "a reported bug", "rows": self.digest}

    def test_rows(self):
        order = {"by": "rows"}
        wrong = [[2, None], [1, 1.5]]
        known = self.entry(order, wrong)
        self.assertTrue(self.well(order, wrong, known))
        self.assertTrue(self.well(order, [[2, None], [1, 1.5 + 1e-13]], known))
        for other in [[[2, None], [1, 1.6]], [[2, None]], [[2, None], [3, 1.5]], [["2", None], [1, "x"]], [[1], [2]], []]:
            self.assertFalse(self.well(order, other, known), other)
            self.assertIn(self.digest, self.output.getvalue())

    def test_order(self):
        wrong = [[2, None], [1, 1.5]]
        # Only the ids are ordered.
        order = {"by": "columns", "columns": [0]}
        self.assertFalse(self.well(order, [[1, None], [2, 1.5]], self.entry(order, wrong)))
        # No order: the same rows in another one are the same.
        order = {"by": "none"}
        known = self.entry(order, [[3, None], [1, 1.5]])
        self.assertTrue(self.well(order, [[1, 1.5], [3, None]], known))

    def test_no_digest(self):
        order = {"by": "rows"}
        wrong = [[2, None], [1, 1.5]]
        for known in ["a reported bug", {"reason": "a reported bug"}, {"rows": self.entry(order, wrong)["rows"]}, None]:
            self.assertFalse(self.well(order, wrong, known), known)

    def test_gone(self):
        order = {"by": "rows"}
        known = self.entry(order, [[2, None], [1, 1.5]])
        self.assertFalse(self.well(order, [[1, 1.5], [2, None]], known))
        self.assertFalse(self.well(order, [], known, "refused"))
        self.assertFalse(self.well(order, [], known, "failed"))


if __name__ == "__main__":
    unittest.main()
