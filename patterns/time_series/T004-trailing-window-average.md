# T004 Trailing Window Average

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/tutorial-window.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: time-series, window, trailing-average

## Problem

Compute a trailing 3-row average over ordered order events.

## SQL

```sql
SELECT o.order_number,
       o.inserted_at,
       o.total,
       AVG(o.total) OVER (
         ORDER BY o.inserted_at
         ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
       ) AS trailing_avg_total
FROM orders AS o
ORDER BY o.inserted_at ASC;
```

## Selecto

```elixir
defmodule Patterns.TimeSeries.T004TrailingWindowAverage do
  @moduledoc """
  The average of each order total and the two before it.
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
    |> Selecto.window_function(:avg, ["total"],
      over: [order_by: [{"inserted_at", :asc}], frame: {:rows, {:preceding, 2}, :current_row}],
      as: "trailing_avg_total"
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
|> Selecto.window_function(:avg, ["total"],
  over: [order_by: [asc("inserted_at")], frame: {:rows, {:preceding, 2}, :current_row}],
  as: "trailing_avg_total"
)
|> Selecto.order_by([asc("inserted_at")])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, selecto_root.inserted_at, selecto_root.total, AVG(selecto_root.total) OVER (ORDER BY selecto_root.inserted_at ASC ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS trailing_avg_total
        from orders selecto_root
        order by selecto_root.inserted_at asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `avg`
- includes keyword: `over`
- includes keyword: `preceding`
- includes keyword: `trailing_avg_total`

## Notes

- A row-based trailing frame gives a stable moving average window.
- This is useful for smoothing noisy time-series metrics.
