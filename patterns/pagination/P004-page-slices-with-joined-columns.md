# P004 Page Slices With Joined Columns

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/queries-order.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: pagination, joins, ordering, deterministic

## Problem

Paginate order rows sorted by joined customer name and order number.

## SQL

```sql
SELECT o.order_number, c.name, o.total
FROM orders AS o
LEFT JOIN customers AS c ON c.id = o.customer_id
ORDER BY c.name ASC, o.order_number ASC
LIMIT 15 OFFSET 30;
```

## Selecto

```elixir
defmodule Patterns.Pagination.P004PageSlicesWithJoinedColumns do
  @moduledoc """
  The third page of 15 orders, sorted by customer name.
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
      fields: [:id, :order_number, :customer_id, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        customer_id: %{type: :integer},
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
      fields: [:id, :name],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  rim :orders, :customer, domain: :customers, keys: [customer_id: :id]

  def query(session) do
    session
    |> Repo.from(:orders)
    |> Repo.select(["order_number", Expr.as("customer.name", "customer_name"), "total"])
    |> Repo.order_by(["customer.name", "order_number"])
    |> Repo.limit(15)
    |> Repo.offset(30)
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
|> Selecto.select(["order_number", "customer.name", "total"])
|> Selecto.order_by([asc("customer.name")])
|> Selecto.order_by([asc("order_number")])
|> Selecto.limit(15)
|> Selecto.offset(30)
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, customer."name", selecto_root.total
        from orders selecto_root left join customers customer on customer.id = selecto_root.customer_id
        order by customer."name" asc, selecto_root.order_number asc

        limit 15
        offset 30
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `left join`
- includes keyword: `order by`
- includes keyword: `limit`
- includes keyword: `offset`

## Notes

- Include tie-breaker columns in ordering for deterministic pagination windows.
- Joined sort keys are useful for user-facing alphabetical listings.
