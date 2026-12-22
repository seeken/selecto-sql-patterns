# A009 Min Max Total By Status

## Metadata

- Source: PostgreSQL Tutorial
- Source URL: https://www.postgresql.org/docs/current/tutorial-agg.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: aggregates, min, max, grouping

## Problem

Compute minimum and maximum order totals for each order status.

## SQL

```sql
SELECT o.status, MIN(o.total) AS min_total, MAX(o.total) AS max_total
FROM orders AS o
GROUP BY o.status
ORDER BY o.status ASC;
```

## Selecto

```elixir
defmodule Patterns.Aggregates.A009MinMaxTotalByStatus do
  @moduledoc """
  The smallest and the largest order total in each status.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :status, :total],
      redact_fields: [],
      columns: %{id: %{type: :integer}, status: %{type: :string}, total: %{type: :decimal}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for grouped rows, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select([
      "status",
      Expr.as(Expr.min("total"), "min_total"),
      Expr.as(Expr.max("total"), "max_total")
    ])
    |> Selecto.group_by(["status"])
    |> Selecto.order_by({"status", :asc})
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
|> Selecto.select(["status", as(min("total"), "min_total"), as(max("total"), "max_total")])
|> Selecto.group_by(["status"])
|> Selecto.order_by([asc("status")])
```

## Selecto Yielded SQL

```sql
select selecto_root.status, MIN(selecto_root.total), MAX(selecto_root.total)
        from orders selecto_root
        group by selecto_root.status

        order by selecto_root.status asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `min`
- includes keyword: `max`
- includes keyword: `group by`

## Notes

- Pairing min/max helps bound value ranges per business state.
- This pattern is useful for anomaly checks and QA dashboards.
