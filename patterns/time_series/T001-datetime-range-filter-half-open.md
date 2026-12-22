# T001 Datetime Range Filter Half-Open

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-datetime.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: time-series, datetime, between, ranges

## Problem

Filter order events to a reporting month window using start-inclusive/end-exclusive bounds.

## SQL

```sql
SELECT o.order_number, o.inserted_at, o.total
FROM orders AS o
WHERE o.inserted_at >= TIMESTAMP '2024-01-01 00:00:00'
  AND o.inserted_at < TIMESTAMP '2024-02-01 00:00:00'
ORDER BY o.inserted_at ASC;
```

## Selecto

```elixir
defmodule Patterns.TimeSeries.T001DatetimeRangeFilterHalfOpen do
  @moduledoc """
  Orders placed in January 2024.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :inserted_at, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        inserted_at: %{type: :naive_datetime},
        total: %{type: :decimal}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  def query(session) do
    session
    |> Repo.from(:orders)
    |> Repo.select(["order_number", "inserted_at", "total"])
    |> Repo.where([
      {"inserted_at", {:>=, ~N[2024-01-01 00:00:00]}},
      {"inserted_at", {:<, ~N[2024-02-01 00:00:00]}}
    ])
    |> Repo.order_by("inserted_at")
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Repo.rows()
  end
end
```

## Selecto Expr

```elixir
import Kernel, except: [in: 2, not: 1]
import Selecto.Expr

Selecto.configure!(order_timeseries_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["order_number", "inserted_at", "total"])
|> Selecto.filter(between("inserted_at", ~N[2024-01-01 00:00:00], ~N[2024-02-01 00:00:00]))
|> Selecto.order_by([asc("inserted_at")])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, selecto_root.inserted_at, selecto_root.total
        from orders selecto_root
        where (( ( selecto_root.inserted_at >= $1  and  selecto_root.inserted_at < $2 ) ))

        order by selecto_root.inserted_at asc
```

**Params:** `[~N[2024-01-01 00:00:00], ~N[2024-02-01 00:00:00]]`

## Expected SQL Shape

- includes keyword: `>=`
- includes keyword: `<`
- includes keyword: `where`
- includes keyword: `order by`

## Notes

- Datetime `:between` compiles to half-open predicates in Selecto.
- Half-open windows prevent boundary double-counting across adjacent periods.
