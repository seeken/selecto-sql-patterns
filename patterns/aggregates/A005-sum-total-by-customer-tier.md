# A005 Sum Total By Customer Tier

## Metadata

- Source: Introduction to SQL
- Source URL: https://github.com/bobbyiliev/introduction-to-sql
- Source License: MIT
- Dialect: postgres
- Tags: aggregates, sum, joins, group-by

## Problem

Aggregate order totals by customer tier.

## SQL

```sql
SELECT c.tier, SUM(o.total) AS tier_total
FROM orders AS o
LEFT JOIN customers AS c ON c.id = o.customer_id
GROUP BY c.tier
ORDER BY c.tier ASC;
```

## Selecto

```elixir
defmodule Patterns.Aggregates.A005SumTotalByCustomerTier do
  @moduledoc """
  The order total of each customer tier.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :customer_id, :total],
      redact_fields: [],
      columns: %{id: %{type: :integer}, customer_id: %{type: :integer}, total: %{type: :decimal}},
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
    |> Selecto.select(["customer.tier", Expr.as(Expr.sum("total"), "tier_total")])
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
|> Selecto.select(["customer.tier", as(sum("total"), "tier_total")])
|> Selecto.group_by(["customer.tier"])
|> Selecto.order_by([asc("customer.tier")])
```

## Selecto Yielded SQL

```sql
select customer.tier, SUM(selecto_root.total)
        from orders selecto_root left join customers customer on customer.id = selecto_root.customer_id
        group by customer.tier

        order by customer.tier asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `sum`
- includes keyword: `left join`
- includes keyword: `group by`

## Notes

- Grouping on joined dimensions is a common OLAP pattern.
- This query can be pivoted later for dashboard slices.
