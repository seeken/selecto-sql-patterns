# Pattern Catalog

Tracking plan for the first rebuild pack plus companion capability guides.

Generated SQL covers PostgreSQL, SQLite, MySQL, MariaDB, and DuckDB. The MSSQL
column records every pattern as unavailable: SQL Server support is a separate
private adapter that this repository does not load.

| Category | Target | Done |
| --- | ---: | ---: |
| Joins | 12 | 12 |
| Aggregates | 10 | 10 |
| Expressions | 4 | 4 |
| Window functions | 10 | 10 |
| Subqueries | 10 | 10 |
| CTEs | 8 | 8 |
| Set operations | 8 | 8 |
| Filtering and predicate logic | 8 | 8 |
| Pagination | 8 | 8 |
| JSON and array | 8 | 8 |
| Query shaping | 11 | 11 |
| Time-series | 12 | 12 |
| Cohort analysis | 4 | 4 |
| Geospatial | 8 | 8 |
| **Total** | **121** | **121** |

## Companion Guides

- `patterns/VIEW_BACKED_DOMAINS_GUIDE.md` for `source_kind`, `readonly`, and
  generated view-backed domains
- `patterns/PUBLISHED_VIEWS_GUIDE.md` for `published_views`, generated DDL, and
  `mix selecto.gen.view`
- `patterns/OVERLAY_DSL_GUIDE.md` for `defjoin/2`, `defschema/2`, and
  association overlays
- `patterns/EXPRESSION_DSL_GUIDE.md` for `Selecto.Expr`, `Selecto.ExprMacros`,
  `group_by/1`, and `~SELECTO`
- `patterns/PORTABLE_WRITES_GUIDE.md` for governed insert, update, upsert,
  delete, tenant scope, foreign-key guards, and atomic cardinality

## Naming

- `J###` for joins
- `A###` for aggregates
- `E###` for expressions
- `W###` for window functions
- `S###` for subqueries
- `C###` for CTEs
- `SO###` for set operations
- `F###` for filtering and predicate logic
- `P###` for pagination
- `JA###` for JSON and array patterns
- `Q###` for query shaping
- `T###` for time-series
- `CA###` for cohort analysis
- `G###` for geospatial
