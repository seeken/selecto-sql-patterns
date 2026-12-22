# E004 Rollup Grouping Helper

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/queries-table-expressions.html#QUERIES-GROUPING-SETS
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: expressions, rollup, grouping

## Problem

Produce detailed order counts plus subtotal rows over customer tier and order
status using a single grouping expression.

## SQL

```sql
SELECT c.tier,
       o.status,
       COUNT(*) AS order_count
FROM orders AS o
LEFT JOIN customers AS c ON c.id = o.customer_id
GROUP BY ROLLUP (c.tier, o.status)
ORDER BY c.tier ASC, o.status ASC;
```

## Selecto

```elixir
defmodule Patterns.Expressions.E004RollupGroupingHelper do
  @moduledoc """
  Order counts by tier and status, with a subtotal for each tier and a grand total.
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

  # Selecto.Repo has no builder for ROLLUP, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["customer.tier", "status", Expr.as(Expr.count("*"), "order_count")])
    |> Selecto.group_by([{:rollup, ["customer.tier", "status"]}])
    |> Selecto.order_by([{"customer.tier", :asc}, {"status", :asc}])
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
|> Selecto.select(["customer.tier", "status", as(count("*"), "order_count")])
|> Selecto.group_by(group_by([rollup([customer.tier, status])]))
|> Selecto.order_by([asc("customer.tier"), asc("status")])
```

## Selecto Yielded SQL

```sql
select customer.tier, selecto_root.status, count(*)
        from orders selecto_root left join customers customer on customer.id = selecto_root.customer_id
        group by rollup( customer.tier, selecto_root.status )

        order by customer.tier asc, selecto_root.status asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `rollup`
- includes keyword: `count(*)`
- includes keyword: `group by`
- includes keyword: `order by`

## Notes

- Adapters that do not support rollup can fall back to plain grouping.
- Use `group_by([rollup(...)])` when a subtotal hierarchy belongs in SQL.
