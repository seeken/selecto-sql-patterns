# T002 Running Total By Timestamp

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/tutorial-window.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: time-series, window, running-total

## Problem

Compute a cumulative order total in timestamp order.

## SQL

```sql
SELECT o.order_number,
       o.inserted_at,
       o.total,
       SUM(o.total) OVER (ORDER BY o.inserted_at) AS running_total
FROM orders AS o
ORDER BY o.inserted_at ASC;
```

## Selecto

```elixir
defmodule Patterns.TimeSeries.T002RunningTotalByTimestamp do
  @moduledoc """
  The running total of the orders in time order.
  """

  use Selecto.Repo.Registry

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

  # Selecto.Repo has no builder for window functions, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["order_number", "inserted_at", "total"])
    |> Selecto.window_function(:sum, ["total"],
      over: [order_by: [{"inserted_at", :asc}]],
      as: "running_total"
    )
    |> Selecto.order_by({"inserted_at", :asc})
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

Selecto.configure!(order_timeseries_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["order_number", "inserted_at", "total"])
|> Selecto.window_function(:sum, ["total"],
  over: [order_by: [asc("inserted_at")]],
  as: "running_total"
)
|> Selecto.order_by([asc("inserted_at")])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, selecto_root.inserted_at, selecto_root.total, SUM(selecto_root.total) OVER (ORDER BY selecto_root.inserted_at ASC) AS running_total
        from orders selecto_root
        order by selecto_root.inserted_at asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `sum`
- includes keyword: `over`
- includes keyword: `order by`
- includes keyword: `running_total`

## Notes

- Window functions keep row-level detail while adding cumulative metrics.
- This shape is common in ledger and event-stream reporting.
