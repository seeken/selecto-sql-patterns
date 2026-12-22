# A003 Average Total By Status

## Metadata

- Source: Introduction to SQL
- Source URL: https://github.com/bobbyiliev/introduction-to-sql
- Source License: MIT
- Dialect: postgres
- Tags: aggregates, avg, group-by

## Problem

Compute average order value for each order status.

## SQL

```sql
SELECT o.status, AVG(o.total) AS avg_total
FROM orders AS o
GROUP BY o.status
ORDER BY o.status ASC;
```

## Selecto

```elixir
defmodule Patterns.Aggregates.A003AverageTotalByStatus do
  @moduledoc """
  The average order total in each status.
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
    |> Selecto.select(["status", Expr.as(Expr.avg("total"), "avg_total")])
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
|> Selecto.select(["status", as(avg("total"), "avg_total")])
|> Selecto.group_by(["status"])
|> Selecto.order_by([asc("status")])
```

## Selecto Yielded SQL

```sql
select selecto_root.status, AVG(selecto_root.total)
        from orders selecto_root
        group by selecto_root.status

        order by selecto_root.status asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `avg`
- includes keyword: `group by`
- includes keyword: `order by`

## Notes

- Uses explicit function selector to retain output alias (`avg_total`).
- Works as a base metric for trend and anomaly checks.
