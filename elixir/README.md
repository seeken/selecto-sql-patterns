# Selecto SQL patterns in Elixir

The 121 patterns of this repository written with `Selecto.Repo`, the repository
layer over [Selecto](https://github.com/seeken/selecto). Each example is one
module that stands alone: copy it into an application that depends on
`selecto_repo` and a database adapter, and it works.

```elixir
Patterns.Joins.J001InnerJoinDeliveredOrders.run(SelectoDBPostgreSQL.Adapter, connection)
```

An example declares the domains it needs with `Selecto.Repo.Registry`, only with
the columns it uses. A domain is a window onto a common database: other domains
can show other parts of the same tables. `query` builds the query from a session
and `run` executes it.

- 37 examples use the query builder of `Selecto.Repo`. `Repo.rows/1` returns maps,
  which also hold the primary key of each row.
- 84 examples need something that builder does not have, such as a grouped query,
  a window function or a CTE. They take the engine from the same session with
  `Session.engine/2`, so its tenant rules still apply, and return the engine's
  `{rows, columns, aliases}`.
- The 8 geospatial examples are written with raw SQL fragments, because Selecto has
  no spatial functions. They are compiled and not run.

`writes/merge-child-deltas.exs` changes an order and its items in one update.

## Layout

- `lib/patterns/` the examples
- `lib/conformance/`, `lib/mix/tasks/` the runner
- `conformance/` the test data, the rows each pattern must return, and the comparison
- `known-differences.json` the examples whose rows differ on a database, with the reason and a
  digest of the rows, so that a new fault in such an example is not taken for the known one
- `native-patterns.json` the examples with the SQL and the result on each database
- `writes/` the nested update and a record of the statements it sent
- `scripts/update_pages.py` puts the examples into the pages under `../patterns/`

## Running

Name three disposable databases. Seeding drops and recreates tables in them.
SQLite and DuckDB run in memory.

```bash
export ATLAS_POSTGRESQL_URL=postgres://postgres@127.0.0.1:5433/patterns
export ATLAS_MYSQL_URL=mysql://root@127.0.0.1:3307/patterns
export ATLAS_MARIADB_URL=mariadb://root@127.0.0.1:3308/patterns

mix deps.get
mix patterns.run                    # all databases; or --only postgresql,sqlite
python3 conformance/test_compare.py
python3 conformance/compare.py tmp/results.json known-differences.json
mix patterns.publish                # run, compare, write the results and the pages
mix patterns.write                  # the nested update; needs PostgreSQL
mix precommit
```

A pattern matches when its rows are those that its source SQL returns on
PostgreSQL. It is refused when Selecto says that the database, or its adapter,
lacks a feature the pattern needs.
