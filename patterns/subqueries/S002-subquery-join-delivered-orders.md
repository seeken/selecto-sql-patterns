# S002 Subquery Join Delivered Orders

## Metadata

- Source: PostgreSQL Exercises
- Source URL: https://github.com/AlisdairO/pgexercises
- Source License: BSD-style
- Dialect: postgres
- Tags: subquery, derived-table, filtering, join

## Problem

Build a filtered orders subquery, then join it to customers for reporting.

## SQL

```sql
SELECT c.name, d.order_number, d.total
FROM customers AS c
LEFT JOIN (
  SELECT o.customer_id, o.order_number, o.total
  FROM orders AS o
  WHERE o.status = 'delivered'
) AS d ON d.customer_id = c.id
ORDER BY c.name ASC;
```

## Selecto

```elixir
defmodule Patterns.Subqueries.S002SubqueryJoinDeliveredOrders do
  @moduledoc """
  Every customer with their delivered orders.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :customers, %{
    name: "Customers",
    source: %{
      source_table: "customers",
      primary_key: :id,
      fields: [:id, :name],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}},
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

    delivered =
      orders
      |> Selecto.select(["customer_id", "order_number", "total"])
      |> Selecto.filter({"status", "delivered"})

    customers
    |> Selecto.join_subquery(:delivered, delivered,
      type: :left,
      on: [%{left: "id", right: "customer_id"}]
    )
    |> Selecto.select(["name", "delivered.order_number", "delivered.total"])
    |> Selecto.order_by({"name", :asc})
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

delivered_orders =
  Selecto.configure!(order_domain_with_customer_join(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(["customer_id", "order_number", "total"])
  |> Selecto.filter(eq("status", "delivered"))

Selecto.configure!(customer_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.join_subquery(:delivered_orders, delivered_orders,
  type: :left,
  on: [%{left: "id", right: "customer_id"}]
)
|> Selecto.select(["name", "delivered_orders.order_number", "delivered_orders.total"])
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name", delivered_orders.order_number, delivered_orders.total
        from customers selecto_root left join (
        select subq_root_orders_delivered_orders.customer_id, subq_root_orders_delivered_orders.order_number, subq_root_orders_delivered_orders.total
        from orders subq_root_orders_delivered_orders
        where (( subq_root_orders_delivered_orders.status = $1 ))
      ) delivered_orders on selecto_root.id = delivered_orders.customer_id
        order by selecto_root."name" asc
```

**Params:** `["delivered"]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `left join (`
- includes keyword: `where`
- includes keyword: `order by`

## Notes

- Useful for moving complex filters into a reusable derived table.
- Keeps outer query focused on projection and result shaping.
