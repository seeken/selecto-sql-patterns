# T010 Daily Status Counts

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-datetime.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: time-series, date-bucket, status-counts

## Problem

Count how many orders reached each status per day.

## SQL

```sql
SELECT date_trunc('day', o.inserted_at) AS day_bucket,
       o.status,
       COUNT(*) AS order_count
FROM orders AS o
GROUP BY date_trunc('day', o.inserted_at), o.status
ORDER BY date_trunc('day', o.inserted_at) ASC, o.status ASC;
```

## Selecto

```elixir
defmodule Patterns.TimeSeries.T010DailyStatusCounts do
  @moduledoc """
  The number of orders in each status on each day.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :status, :inserted_at],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        status: %{type: :string},
        inserted_at: %{type: :naive_datetime}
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
      "status",
      Expr.as(Expr.count("*"), "order_count")
    ])
    |> Selecto.group_by([day, "status"])
    |> Selecto.order_by([{day, :asc}, {"status", :asc}])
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
|> Selecto.select([as(day_bucket, "day_bucket"), "status", as(count("*"), "order_count")])
|> Selecto.group_by([day_bucket, "status"])
|> Selecto.order_by([{day_bucket, :asc}, asc("status")])
```

## Selecto Yielded SQL

```sql
select DATE_TRUNC('day', selecto_root.inserted_at), selecto_root.status, count(*)
        from orders selecto_root
        group by DATE_TRUNC('day', selecto_root.inserted_at), selecto_root.status

        order by DATE_TRUNC('day', selecto_root.inserted_at) asc, selecto_root.status asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `date_trunc('day'`
- includes keyword: `status`
- includes keyword: `count`
- includes keyword: `group by`

## Notes

- Group by both the bucket expression and the categorical status dimension.
