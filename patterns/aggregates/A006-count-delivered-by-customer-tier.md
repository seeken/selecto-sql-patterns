# A006 Count Delivered By Customer Tier

## Metadata

- Source: Database Design - 2nd Edition
- Source URL: https://opentextbc.ca/dbdesign01/
- Source License: CC BY 4.0
- Dialect: postgres
- Tags: aggregates, count, joins, filtering

## Problem

Count delivered orders by customer tier.

## SQL

```sql
SELECT c.tier, COUNT(*) AS delivered_orders
FROM orders AS o
LEFT JOIN customers AS c ON c.id = o.customer_id
WHERE o.status = 'delivered'
GROUP BY c.tier
ORDER BY c.tier ASC;
```

## Selecto

```elixir
defmodule Patterns.Aggregates.A006CountDeliveredByCustomerTier do
  @moduledoc """
  The number of delivered orders in each customer tier.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :customer_id, :status],
      redact_fields: [],
      columns: %{id: %{type: :integer}, customer_id: %{type: :integer}, status: %{type: :string}},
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

  # Selecto.Repo has no builder for grouped rows, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["customer.tier", Expr.as(Expr.count("*"), "delivered_orders")])
    |> Selecto.filter({"status", "delivered"})
    |> Selecto.group_by(["customer.tier"])
    |> Selecto.order_by(Expr.asc_nulls_last("customer.tier"))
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
|> Selecto.select(["customer.tier", count("*")])
|> Selecto.filter(eq("status", "delivered"))
|> Selecto.group_by(["customer.tier"])
|> Selecto.order_by([asc("customer.tier")])
```

## Selecto Yielded SQL

```sql
select customer.tier, count(*)
        from orders selecto_root left join customers customer on customer.id = selecto_root.customer_id
        where (( selecto_root.status = $1 ))

        group by customer.tier

        order by customer.tier asc
```

**Params:** `["delivered"]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `count`
- includes keyword: `where`
- includes keyword: `group by`

## Notes

- Combines root-side filtering with joined dimension aggregation.
- Useful for fulfillment/operations summaries.
