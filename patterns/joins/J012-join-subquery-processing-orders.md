# J012 Join Subquery Processing Orders

## Metadata

- Source: PostgreSQL Tutorial
- Source URL: https://www.postgresql.org/docs/current/tutorial-sql.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: joins, subquery, filtering

## Problem

Join customers to a filtered order subquery to attach processing order numbers.

## SQL

```sql
SELECT c.name, c.tier, po.order_number
FROM customers AS c
LEFT JOIN (
  SELECT o.customer_id, o.order_number
  FROM orders AS o
  WHERE o.status = 'processing'
) AS po ON po.customer_id = c.id
ORDER BY c.name ASC;
```

## Selecto

Shared domain configuration: [Join Domain Configuration](./DOMAIN_CONFIGURATION.md).

```elixir
defmodule Patterns.Joins.J012JoinSubqueryProcessingOrders do
  @moduledoc """
  Every customer with the numbers of their processing orders.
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
      fields: [:id, :customer_id, :order_number, :status],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        customer_id: %{type: :integer},
        order_number: %{type: :string},
        status: %{type: :string}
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

    processing =
      orders
      |> Selecto.select(["customer_id", "order_number"])
      |> Selecto.filter({"status", "processing"})

    customers
    |> Selecto.join_subquery(:processing, processing,
      type: :left,
      on: [%{left: "id", right: "customer_id"}]
    )
    |> Selecto.select(["name", "tier", "processing.order_number"])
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

processing_orders =
  Selecto.configure!(order_domain_with_customer_join(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(["customer_id", "order_number"])
  |> Selecto.filter(eq("status", "processing"))

Selecto.configure!(customer_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.join_subquery(:processing_orders, processing_orders,
  type: :left,
  on: [%{left: "id", right: "customer_id"}]
)
|> Selecto.select(["name", "tier", "processing_orders.order_number"])
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name", selecto_root.tier, processing_orders.order_number
        from customers selecto_root left join (
        select subq_root_orders_processing_orders.customer_id, subq_root_orders_processing_orders.order_number
        from orders subq_root_orders_processing_orders
        where (( subq_root_orders_processing_orders.status = $1 ))
      ) processing_orders on selecto_root.id = processing_orders.customer_id
        order by selecto_root."name" asc
```

**Params:** `["processing"]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `left join`
- includes keyword: `where`
- includes keyword: `order by`

## Notes

- Subquery joins are useful for enriching entities with workflow-state slices.
- Keep join keys explicit in `on` so correlation remains obvious.

## References

- [Join Domain Configuration](./DOMAIN_CONFIGURATION.md)
