# W005 Moving Average Total

## Metadata

- Source: Structured Query Language (Wikibooks)
- Source URL: https://en.wikibooks.org/wiki/Structured_Query_Language/Window_functions
- Source License: CC BY-SA 4.0
- Dialect: postgres
- Tags: windows, moving-average, frame, avg

## Problem

Compute a running moving average of order totals.

## SQL

```sql
SELECT
  o.id,
  o.total,
  AVG(o.total) OVER (
    ORDER BY o.id
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
  ) AS moving_avg_total
FROM orders AS o;
```

## Selecto

```elixir
defmodule Patterns.Windows.W005MovingAverageTotal do
  @moduledoc """
  The average of the order totals so far.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :total],
      redact_fields: [],
      columns: %{id: %{type: :integer}, total: %{type: :decimal}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for window functions, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["id", "total"])
    |> Selecto.window_function(:avg, ["total"],
      over: [order_by: [{"id", :asc}], frame: {:rows, :unbounded_preceding, :current_row}],
      as: "moving_avg_total"
    )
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

Selecto.configure!(order_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["id", "total"])
|> Selecto.window_function(:avg, ["total"],
  over: [order_by: [asc("id")], frame: {:rows, :unbounded_preceding, :current_row}],
  as: "moving_avg_total"
)
```

## Selecto Yielded SQL

```sql
select selecto_root.id, selecto_root.total, AVG(selecto_root.total) OVER (ORDER BY selecto_root.id ASC ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS moving_avg_total
        from orders selecto_root
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `avg`
- includes keyword: `rows between`
- includes keyword: `current row`

## Notes

- Frame configuration controls exactly which prior rows are included.
- This pattern is useful for smoothing noisy series.
