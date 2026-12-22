# C001 With CTE Order Totals

## Metadata

- Source: PostgreSQL Tutorial
- Source URL: https://www.postgresql.org/docs/current/tutorial-sql.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: cte, with, joins, reusable-query

## Problem

Create a reusable CTE for order totals, then auto-join it to the root query.

## SQL

```sql
WITH order_totals (id, total) AS (
  SELECT o.id, o.total
  FROM orders AS o
  WHERE o.status = 'delivered'
)
SELECT o.order_number, ot.total
FROM orders AS o
LEFT JOIN order_totals AS ot ON ot.id = o.id;
```

## Selecto

```elixir
defmodule Patterns.Ctes.C001WithCteOrderTotals do
  @moduledoc """
  Every order beside the total that a CTE holds for delivered orders.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :status, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        status: %{type: :string},
        total: %{type: :decimal}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for common table expressions, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.with_cte(
      "order_totals",
      fn ->
        orders
        |> Selecto.select(["id", "total"])
        |> Selecto.filter({"status", "delivered"})
      end,
      columns: ["id", "total"],
      join: [owner_key: :id, related_key: :id]
    )
    |> Selecto.select(["order_number", "order_totals.total"])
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

Selecto.configure!(order_domain_with_customer_join(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.with_cte(
  "order_totals",
  fn ->
    Selecto.configure!(order_domain_with_customer_join(), connection,
      adapter: SelectoDBPostgreSQL.Adapter,
      validate: false
    )
    |> Selecto.select(["id", "total"])
    |> Selecto.filter(eq("status", "delivered"))
  end,
  columns: ["id", "total"],
  join: true
)
|> Selecto.select(["order_number", "order_totals.total"])
```

## Selecto Yielded SQL

```sql
WITH order_totals (id, total) AS (

        select cte_order_totals.id, cte_order_totals.total
        from orders cte_order_totals
        where (( cte_order_totals.status = $1 ))

)

        select selecto_root.order_number, order_totals.total
        from orders selecto_root left join order_totals order_totals on order_totals.id = selecto_root.id
```

**Params:** `["delivered"]`

## Expected SQL Shape

- includes keyword: `with`
- includes keyword: `select`
- includes keyword: `left join`
- includes keyword: `where`

## Notes

- `join: true` infers join keys/fields from the declared CTE columns.
- CTE SQL remains parameterized when filters are present.
