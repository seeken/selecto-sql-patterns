# J003 Join Subquery High Value Orders

## Metadata

- Source: PostgreSQL Exercises
- Source URL: https://github.com/AlisdairO/pgexercises
- Source License: BSD-style
- Dialect: postgres
- Tags: joins, derived-table, join-subquery, filtering

## Problem

Join customers to a filtered order subquery so we only see high-value delivered orders.

## SQL

```sql
SELECT c.name, c.tier, h.order_number, h.total
FROM customers AS c
INNER JOIN (
  SELECT o.customer_id, o.order_number, o.total
  FROM orders AS o
  WHERE o.status = 'delivered' AND o.total > 1000
) AS h ON c.id = h.customer_id
ORDER BY h.total DESC;
```

## Selecto

```elixir
defmodule Patterns.Joins.J003JoinSubqueryHighValueOrders do
  @moduledoc """
  Customers joined to their high-value delivered orders.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :customers, %{
    name: "Customers",
    source: %{
      source_table: "customers",
      primary_key: :id,
      fields: [:id, :name, :tier],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}, tier: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :customer_id, :order_number, :status, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        customer_id: %{type: :integer},
        order_number: %{type: :string},
        status: %{type: :string},
        total: %{type: :decimal}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for derived tables, so this uses the session's engine.
  def query(session) do
    {:ok, customers} = Session.engine(session, :customers)
    {:ok, orders} = Session.engine(session, :orders)

    high_value =
      orders
      |> Selecto.select(["customer_id", "order_number", "total"])
      |> Selecto.filter([{"status", "delivered"}, {"total", {:>, 1000}}])

    customers
    |> Selecto.join_subquery(:high_value, high_value,
      type: :inner,
      on: [%{left: "id", right: "customer_id"}]
    )
    |> Selecto.select(["name", "tier", "high_value.order_number", "high_value.total"])
    |> Selecto.order_by({"high_value.total", :desc})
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

high_value_delivered_orders =
  Selecto.configure!(order_domain_with_customer_join(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(["customer_id", "order_number", "total"])
  |> Selecto.filter(compact_and([eq("status", "delivered"), gt("total", 1000)]))

Selecto.configure!(customer_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.join_subquery(:high_value_delivered, high_value_delivered_orders,
  type: :inner,
  on: [%{left: "id", right: "customer_id"}]
)
|> Selecto.select([
  "name",
  "tier",
  "high_value_delivered.order_number",
  "high_value_delivered.total"
])
|> Selecto.order_by(desc("high_value_delivered.total"))
```

## Selecto Yielded SQL

```sql
select selecto_root."name", selecto_root.tier, high_value_delivered.order_number, high_value_delivered.total
        from customers selecto_root inner join (
        select subq_root_orders_high_value_delivered.customer_id, subq_root_orders_high_value_delivered.order_number, subq_root_orders_high_value_delivered.total
        from orders subq_root_orders_high_value_delivered
        where (((( subq_root_orders_high_value_delivered.status = $1 ) and ( subq_root_orders_high_value_delivered.total > $2 ))))
      ) high_value_delivered on selecto_root.id = high_value_delivered.customer_id
        order by high_value_delivered.total desc
```

**Params:** `["delivered", 1000]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `inner join`
- includes keyword: `from (`
- includes keyword: `where`
- includes keyword: `order by`

## Notes

- This pattern keeps aggregate or pre-filter logic isolated in a reusable subquery.
- Subquery parameters remain parameterized when merged into outer SQL.
