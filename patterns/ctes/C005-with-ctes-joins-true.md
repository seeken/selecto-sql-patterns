# C005 With CTEs Joins True

## Metadata

- Source: PostgreSQL Tutorial
- Source URL: https://www.postgresql.org/docs/current/tutorial-sql.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: cte, with, auto-join, inferred-keys

## Problem

Attach a CTE and rely on automatic join inference with `joins: true`.

## SQL

```sql
WITH order_totals (id, total) AS (
  SELECT o.id, o.total
  FROM orders AS o
)
SELECT o.order_number, ot.total
FROM orders AS o
LEFT JOIN order_totals AS ot ON ot.id = o.id;
```

## Selecto

```elixir
defmodule Patterns.Ctes.C005WithCtesJoinsTrue do
  @moduledoc """
  A CTE whose join keys Selecto infers.
  """

  use Selecto.Repo.Registry

  alias Selecto.Advanced.CTE
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :total],
      redact_fields: [],
      columns: %{id: %{type: :integer}, order_number: %{type: :string}, total: %{type: :decimal}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for common table expressions, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    order_totals =
      CTE.create_cte("order_totals", fn -> Selecto.select(orders, ["id", "total"]) end,
        columns: ["id", "total"]
      )

    orders
    |> Selecto.with_ctes([order_totals], joins: true)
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

order_totals_cte =
  Selecto.Advanced.CTE.create_cte(
    "order_totals",
    fn ->
      Selecto.configure!(order_domain_with_customer_join(), connection,
        adapter: SelectoDBPostgreSQL.Adapter,
        validate: false
      )
      |> Selecto.select(["id", "total"])
    end,
    columns: ["id", "total"]
  )

Selecto.configure!(order_domain_with_customer_join(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.with_ctes([order_totals_cte], joins: true)
|> Selecto.select(["order_number", "order_totals.total"])
```

## Selecto Yielded SQL

```sql
WITH order_totals (id, total) AS (

        select cte_order_totals.id, cte_order_totals.total
        from orders cte_order_totals
)

        select selecto_root.order_number, order_totals.total
        from orders selecto_root left join order_totals order_totals on order_totals.id = selecto_root.id
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `with`
- includes keyword: `left join`
- includes keyword: `order_totals`
- includes keyword: `select`

## Notes

- `joins: true` infers join keys from declared CTE columns and root schema.
- Keeps CTE wiring concise when naming conventions are consistent.
