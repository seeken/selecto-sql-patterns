# T003 Bucket By Day Projection

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-datetime.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: time-series, date-trunc, bucket

## Problem

Project each order row into a day-level bucket for downstream reporting.

## SQL

```sql
SELECT o.order_number,
       date_trunc('day', o.inserted_at) AS day_bucket,
       o.total
FROM orders AS o
ORDER BY o.inserted_at ASC;
```

## Selecto

```elixir
defmodule Patterns.TimeSeries.T003BucketByDayProjection do
  @moduledoc """
  Each order with the day it was placed.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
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
    |> Repo.select([
      "order_number",
      Expr.as(Expr.date_trunc(:day, "inserted_at"), "day_bucket"),
      "total"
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
|> Selecto.select(["order_number", as(date_trunc(:day, "inserted_at"), "day_bucket"), "total"])
|> Selecto.order_by([asc("inserted_at")])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, DATE_TRUNC('day', selecto_root.inserted_at), selecto_root.total
        from orders selecto_root
        order by selecto_root.inserted_at asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `date_trunc('day'`
- includes keyword: `selecto_root.inserted_at`
- includes keyword: `order by`
- includes keyword: `from orders`

## Notes

- Day-bucket projections are useful as a staging step before aggregation.
- Keep bucket expressions explicit and named for downstream consumers.
