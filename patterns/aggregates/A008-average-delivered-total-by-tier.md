# A008 Average Delivered Total By Tier

## Metadata

- Source: Database Design - 2nd Edition
- Source URL: https://opentextbc.ca/dbdesign01/
- Source License: CC BY 4.0
- Dialect: postgres
- Tags: aggregates, avg, joins, filtering

## Problem

Compute the average delivered order value per customer tier.

## SQL

```sql
SELECT c.tier, AVG(o.total) AS avg_delivered_total
FROM orders AS o
LEFT JOIN customers AS c ON c.id = o.customer_id
WHERE o.status = 'delivered'
GROUP BY c.tier
ORDER BY c.tier ASC;
```

## Selecto

```elixir
defmodule Patterns.Aggregates.A008AverageDeliveredTotalByTier do
  @moduledoc """
  The average delivered order total in each customer tier.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :customer_id, :status, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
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

  # Selecto.Repo has no builder for grouped rows, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["customer.tier", Expr.as(Expr.avg("total"), "avg_delivered_total")])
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
|> Selecto.select(["customer.tier", as(avg("total"), "avg_delivered_total")])
|> Selecto.filter(eq("status", "delivered"))
|> Selecto.group_by(["customer.tier"])
|> Selecto.order_by([asc("customer.tier")])
```

## Selecto Yielded SQL

```sql
select customer.tier, AVG(selecto_root.total)
        from orders selecto_root left join customers customer on customer.id = selecto_root.customer_id
        where (( selecto_root.status = $1 ))

        group by customer.tier

        order by customer.tier asc
```

**Params:** `["delivered"]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `avg`
- includes keyword: `where`
- includes keyword: `group by`

## Notes

- Keeps business slice (`delivered`) in the root filter layer.
- Outputs a useful per-tier spend quality metric.
