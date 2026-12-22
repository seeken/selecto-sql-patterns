# selecto-sql-patterns

Open-source SQL examples rebuilt as Selecto patterns.

This repository is a working set of query patterns we can reuse for docs, tests,
and regression checks across the Selecto ecosystem.

> Disclaimer: This project is actively in progress and is being used to refine
> the Selecto interface. Patterns and APIs may evolve as that work continues.

## Goals

- Build practical SQL-to-Selecto examples from permissively licensed sources.
- Keep clear source attribution and licensing for every imported pattern.
- Group patterns by topic so we can cover common real-world query shapes.
- Make examples runnable and testable with expected SQL output checks.
- Add companion guides for Selecto capability areas that are adjacent to SQL
  pattern authoring but not a single query shape on their own.

## Current Scope

- Joins
- Aggregates
- Expressions
- Window functions
- Subqueries
- CTEs
- Set operations
- Filtering and predicate logic
- Pagination
- JSON and array
- Query shaping
- Time-series
- Cohort analysis
- Geospatial

## Repository Layout

- `attribution/sources.md` source list and license notes
- `patterns/` query patterns grouped by topic
- `patterns/EXPRESSION_DSL_GUIDE.md` guidance for using `Selecto.Expr` and macro-based examples
- `patterns/_template.md` pattern authoring template
- `patterns/joins/DOMAIN_CONFIGURATION.md` shared domain setup for join-focused examples
- `patterns/ESCAPE_HATCH_GUIDE.md` rules for lateral/raw SQL escape-hatch patterns
- `patterns/VIEW_BACKED_DOMAINS_GUIDE.md` view and materialized-view source metadata
- `patterns/PUBLISHED_VIEWS_GUIDE.md` published view specs and DDL generation
- `patterns/OVERLAY_DSL_GUIDE.md` additive overlay authoring for joins and schemas
- `patterns/PORTABLE_WRITES_GUIDE.md` domain-governed write preview patterns
- `elixir/` the patterns as runnable modules on `Selecto.Repo`, with the runner and the
  comparison that check their rows on five databases
- `CATALOG.md` high-level tracking for planned pattern coverage
- `scripts/verify_examples.exs` runs `Selecto.to_sql/1` for every published pattern example

## Notes

- Prefer paraphrasing plus original SQL examples over copying large source text.
- Keep attribution in each pattern file.
- For SQL assertions in tests, prefer case-insensitive keyword checks.
- For lateral/raw SQL examples, follow `patterns/ESCAPE_HATCH_GUIDE.md`.
- Prefer `Selecto.Expr` and `Selecto.ExprMacros` in new examples when they make patterns easier to read.
- Companion guides document view publication, overlay authoring, and related
  domain-shaping surfaces that are not part of the 120-query pattern matrix.

## Verify Examples

### SQL Server

The MSSQL column is kept in every export but records each pattern as
unavailable. SQL Server support is a separately licensed, private adapter, and
these scripts do not load it (the frozen `selecto_db_mssql` package is no
longer used because the core's SQL Server lowerings moved to the private
adapter). `SELECTO_ADAPTER_OUTPUTS.json`, `SELECTO_YIELDED_SQL.md`, and
`SELECTO_LIVE_VALIDATION.json` therefore show MSSQL as unavailable.

Run all current examples through `Selecto.to_sql/1` for the configured adapter matrix:

```bash
elixir scripts/verify_examples.exs
```

Export yielded SQL for all examples:

```bash
elixir scripts/verify_examples.exs --dump-sql patterns/SELECTO_YIELDED_SQL.md
```

Export the adapter matrix consumed by the site toggle:

```bash
elixir scripts/verify_examples.exs --dump-adapter-json patterns/SELECTO_ADAPTER_OUTPUTS.json
```

Export the Expr examples consumed by the site command-mode toggle:

```bash
elixir scripts/verify_examples.exs --dump-expr-json patterns/SELECTO_EXPR_EXAMPLES.json
```

Sync the pattern markdown files so each one includes a `## Selecto Expr` section:

```bash
python scripts/sync_yielded_sections.py
python scripts/sync_expr_sections.py
```

Run the real-DB smoke validation harness and export execution status:

```bash
elixir scripts/validate_live_examples.exs --output patterns/SELECTO_LIVE_VALIDATION.json
```

The live harness pulls local adapter repos when available. Override their
locations with `SELECTO_DB_POSTGRESQL_PATH`, `SELECTO_DB_MYSQL_PATH`,
`SELECTO_DB_MARIADB_PATH`, `SELECTO_DB_SQLITE_PATH`, and
`SELECTO_DB_DUCKDB_PATH`. Configure real database connections with
`SELECTO_LIVE_POSTGRES_*`, `SELECTO_LIVE_MYSQL_*`, and `SELECTO_LIVE_MARIADB_*`;
SQLite and DuckDB use `SELECTO_LIVE_SQLITE_PATH` and `SELECTO_LIVE_DUCKDB_PATH`
(`:memory:` works) or temporary files.

Verify portable write previews against the current write-capable adapter:

```bash
elixir scripts/verify_portable_writes.exs
```

## Browse as HTML

Build the static HTML book locally:

```bash
python scripts/build_book_site.py
```

Then open `_site/index.html` in a browser.

Each pattern page keeps the original SQL visible and adds adapter switchers for
PostgreSQL, SQLite, MySQL, MariaDB, MSSQL (unavailable, see above), and DuckDB,
plus a command-mode toggle
for classic vs Expr Selecto examples and live-validation status badges when available.

This repository also includes a GitHub Pages workflow at
`.github/workflows/deploy-pages.yml` that publishes the generated site from `_site`
when GitHub Pages is available for the repository plan.

## Elixir construction examples

The `Selecto` block of a page is a whole module from `elixir/lib/patterns/`. It
declares its own domains, takes an adapter and a connection, and returns the rows.
See [`elixir/README.md`](elixir/README.md) for how to run and check them. After
changing an example, run `mix patterns.publish` in `elixir/`; it updates the pages.

The generated `Selecto Expr` block builds the same pattern with the expression
macros on `Selecto.configure!/3`. Bind `connection` to a live Postgrex connection
owned by your caller; the explicit `SelectoDBPostgreSQL.Adapter` selects its SQL
dialect. Adapter tabs select their adapter at construction; supply a connection
for that backend when using those calls. These blocks build SQL; the domain and
subquery helper functions in them describe the synthetic fixtures of
`scripts/verify_examples.exs`. For a recoverable configuration refusal, use
`Selecto.configure/3` and handle its `{:ok, engine}` or `{:error, error}` result
before building a query.
