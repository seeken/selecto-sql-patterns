# S010 Not Exists Correlated With Params

## Metadata

- Source: SQL Notes for Professionals
- Source URL: http://goalkicker.com/SQLBook/
- Source License: CC BY-SA (Stack Overflow Documentation derivative)
- Dialect: postgres
- Tags: subquery, not-exists, correlated, params

## Problem

Keep processing orders while excluding rows whose customers match a disallowed tier.

## SQL

```sql
SELECT o.order_number, o.customer_id, o.total
FROM orders AS o
WHERE o.status = 'processing'
  AND NOT EXISTS (
    SELECT 1
    FROM customers AS c
    WHERE c.id = o.customer_id
      AND c.tier = 'suspended'
  )
ORDER BY o.total DESC;
```

## Selecto

```elixir
defmodule Patterns.Subqueries.S010NotExistsCorrelatedWithParams do
  @moduledoc """
  Processing orders whose customer is not suspended.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :customer_id, :status, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        customer_id: %{type: :integer},
        status: %{type: :string},
        total: %{type: :decimal}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  domain :customers, %{
    name: "Customers",
    source: %{
      source_table: "customers",
      primary_key: :id,
      fields: [:id, :tier],
      redact_fields: [],
      columns: %{id: %{type: :integer}, tier: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  rim :orders, :customer, domain: :customers, keys: [customer_id: :id]

  # Selecto.Repo has no builder for NOT EXISTS, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["order_number", "customer_id", "total"])
    |> Selecto.filter([
      {"status", "processing"},
      Expr.not(Expr.related_exists("customer", {"tier", "suspended"}))
    ])
    |> Selecto.order_by({"total", :desc})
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
|> Selecto.select(["order_number", "customer_id", "total"])
|> Selecto.filter(eq("status", "processing"))
|> Selecto.filter(not related_exists("customer", eq("tier", "suspended")))
|> Selecto.order_by([desc("total")])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, selecto_root.customer_id, selecto_root.total
        from orders selecto_root
        where (( selecto_root.status = $1 ) and (not (  EXISTS (
        select 1
        from customers selecto_rr_1
        where (( selecto_rr_1.tier = $2 ) and ( selecto_rr_1.id = selecto_root.customer_id ))
      )  ) ))

        order by selecto_root.total desc
```

**Params:** `["processing", "suspended"]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `not (`
- includes keyword: `exists (`
- includes keyword: `$1`

## Notes

- Wrapping `related_exists` in `:not` keeps the orders without a matching customer, including orders with no customer at all.
- The correlation comes from the declared `customer` association, and the tier is bound.
