# J001 Inner Join Delivered Orders

## Metadata

- Source: Introduction to SQL
- Source URL: https://github.com/bobbyiliev/introduction-to-sql
- Source License: MIT
- Dialect: postgres
- Tags: joins, inner-join, filtering, ordering

## Problem

Return delivered orders with the customer name in one result set.

## SQL

```sql
SELECT o.order_number, c.name AS customer_name
FROM orders AS o
INNER JOIN customers AS c ON c.id = o.customer_id
WHERE o.status = 'delivered'
ORDER BY o.order_number ASC;
```

## Selecto

Shared domain configuration: [Join Domain Configuration](./DOMAIN_CONFIGURATION.md).

```elixir
defmodule Patterns.Joins.J001InnerJoinDeliveredOrders do
  @moduledoc """
  Delivered orders with the customer's name.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :customer_id, :status],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        customer_id: %{type: :integer},
        status: %{type: :string}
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
      fields: [:id, :name],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # An inner join leaves out the orders that have no customer.
  rim :orders, :customer, domain: :customers, keys: [customer_id: :id], join_type: :inner

  def query(session) do
    session
    |> Repo.from(:orders)
    |> Repo.select(["order_number", Expr.as("customer.name", "customer_name")])
    |> Repo.where(status: "delivered")
    |> Repo.order_by("order_number")
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Repo.rows()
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
|> Selecto.select(["order_number", "customer.name"])
|> Selecto.filter(not_null("customer.id"))
|> Selecto.filter(eq("status", "delivered"))
|> Selecto.order_by([asc("order_number")])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, customer."name"
        from orders selecto_root left join customers customer on customer.id = selecto_root.customer_id
        where (( customer.id is not null ) and ( selecto_root.status = $1 ))

        order by selecto_root.order_number asc
```

**Params:** `["delivered"]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `left join`
- includes keyword: `is not null`
- includes keyword: `where`
- includes keyword: `order by`

## Notes

- Uses the domain-configured customer join and an `IS NOT NULL` guard for inner-join equivalent semantics.
- Keeps filters parameterized through Selecto.

## References

- [Join Domain Configuration](./DOMAIN_CONFIGURATION.md)
