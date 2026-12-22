# A007 Sum And Count By Status

## Metadata

- Source: Introduction to SQL
- Source URL: https://github.com/bobbyiliev/introduction-to-sql
- Source License: MIT
- Dialect: postgres
- Tags: aggregates, sum, count, group-by

## Problem

Return total revenue and row count per order status.

## SQL

```sql
SELECT
  o.status,
  SUM(o.total) AS total_amount,
  COUNT(*) AS row_count
FROM orders AS o
GROUP BY o.status
ORDER BY o.status ASC;
```

## Selecto

```elixir
defmodule Patterns.Aggregates.A007SumAndCountByStatus do
  @moduledoc """
  The order total and the number of orders in each status.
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
      Expr.as(Expr.sum("total"), "total_amount"),
      Expr.as(Expr.count("*"), "row_count")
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
|> Selecto.select(["status", as(sum("total"), "total_amount"), count("*")])
|> Selecto.group_by(["status"])
|> Selecto.order_by([asc("status")])
```

## Selecto Yielded SQL

```sql
select selecto_root.status, SUM(selecto_root.total), count(*)
        from orders selecto_root
        group by selecto_root.status

        order by selecto_root.status asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `sum`
- includes keyword: `count`
- includes keyword: `group by`

## Notes

- Combines two aggregate views in one grouped query.
- Useful as a compact status KPI summary.
