# Escape Hatch Guide

Use this guide for patterns that rely on raw SQL snippets or lateral joins.

## When To Use

- Use standard Selecto APIs first (`join_subquery`, `with_cte`, `with_values`, normal filters).
- Use `lateral_join` only when the joined query shape is naturally lateral.
- Use raw SQL snippets only for constructs that are not yet ergonomic in Selecto.

## Required Rules

- Keep raw SQL snippets minimal and colocated with the pattern that needs them.
- Never interpolate untrusted values into SQL strings.
- Pass dynamic values as bind params (`$1`, `$2`, ...).
- Prefer stable alias names for lateral joins and raw selector refs.
- Tag pattern metadata with `escape-hatch` for discoverability.

## Verification Checklist

- Verify every escape-hatch pattern with `Selecto.to_sql/1`.
- Assert key SQL fragments case-insensitively in `scripts/verify_examples.exs`.
- Assert bind placeholder presence when params are expected.
- Keep root query predicates and raw predicates logically separated.

## Explicit Escape-Hatch Usage

```elixir
# A predicate from an extension Selecto does not model (G001)
{:raw_sql_filter, "ST_DWithin(selecto_root.geom, ST_SetSRID(ST_MakePoint(-73.9857, 40.7484), 4326), 1000)"}
```

A column of a lateral join, a correlated `EXISTS` and a date bucket need no raw
SQL: use `Expr.lateral_field/2` with `preserve_projection_aliases: true` (J007),
`Expr.related_exists/2` (S003, S006, S010) and `Expr.date_trunc/2` (T003, T009,
T010, CA002).
