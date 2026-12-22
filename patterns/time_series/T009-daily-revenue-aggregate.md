# T009 Daily Revenue Aggregate

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-datetime.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: time-series, date-bucket, aggregate

## Problem

Roll order events up to a daily grain with total revenue and order count.

## SQL

```sql
SELECT date_trunc('day', o.inserted_at) AS day_bucket,
       SUM(o.total) AS daily_total,
       COUNT(*) AS order_count
FROM orders AS o
GROUP BY date_trunc('day', o.inserted_at)
ORDER BY date_trunc('day', o.inserted_at) ASC;
```

## Selecto

```elixir
defmodule Patterns.TimeSeries.T009DailyRevenueAggregate do
  @moduledoc """
  Revenue and the number of orders on each day.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :inserted_at, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        inserted_at: %{type: :naive_datetime},
        total: %{type: :decimal}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for grouped rows, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)
    day = Expr.date_trunc(:day, "inserted_at")

    orders
    |> Selecto.select([
      Expr.as(day, "day_bucket"),
      Expr.as(Expr.sum("total"), "daily_total"),
      Expr.as(Expr.count("*"), "order_count")
    ])
    |> Selecto.group_by([day])
    |> Selecto.order_by({day, :asc})
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
```

## Selecto Expr

```elixir
import Kernel, except: [in: 2, not: 1]
import Selecto.Expr

day_bucket = date_trunc(:day, "inserted_at")

Selecto.configure!(order_timeseries_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select([
  as(day_bucket, "day_bucket"),
  as(sum("total"), "daily_total"),
  as(count("*"), "order_count")
])
|> Selecto.group_by([day_bucket])
|> Selecto.order_by({day_bucket, :asc})
```

## Selecto Yielded SQL

```sql
select DATE_TRUNC('day', selecto_root.inserted_at), SUM(selecto_root.total), count(*)
        from orders selecto_root
        group by DATE_TRUNC('day', selecto_root.inserted_at)

        order by DATE_TRUNC('day', selecto_root.inserted_at) asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `date_trunc('day'`
- includes keyword: `sum`
- includes keyword: `group by`
- includes keyword: `order by`

## Notes

- The same `date_trunc/2` expression selects, groups and orders, and the bucket
  stays a timestamp.
