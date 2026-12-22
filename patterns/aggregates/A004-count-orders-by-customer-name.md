# A004 Count Orders By Customer Name

## Metadata

- Source: Database Design - 2nd Edition
- Source URL: https://opentextbc.ca/dbdesign01/
- Source License: CC BY 4.0
- Dialect: postgres
- Tags: aggregates, joins, count, group-by

## Problem

Count how many orders each customer has placed.

## SQL

```sql
SELECT c.name, COUNT(*) AS order_count
FROM orders AS o
LEFT JOIN customers AS c ON c.id = o.customer_id
GROUP BY c.name
ORDER BY c.name ASC;
```

## Selecto

```elixir
defmodule Patterns.Aggregates.A004CountOrdersByCustomerName do
  @moduledoc """
  The number of orders of each customer name.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :customer_id],
      redact_fields: [],
      columns: %{id: %{type: :integer}, customer_id: %{type: :integer}},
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

  # Selecto.Repo has no builder for grouped rows, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["customer.name", Expr.as(Expr.count("*"), "order_count")])
    |> Selecto.group_by(["customer.name"])
    |> Selecto.order_by(Expr.asc_nulls_last("customer.name"))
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
|> Selecto.select(["customer.name", count("*")])
|> Selecto.group_by(["customer.name"])
|> Selecto.order_by([asc("customer.name")])
```

## Selecto Yielded SQL

```sql
select customer."name", count(*)
        from orders selecto_root left join customers customer on customer.id = selecto_root.customer_id
        group by customer."name"

        order by customer."name" asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `count`
- includes keyword: `left join`
- includes keyword: `group by`

## Notes

- Aggregating on joined display fields is common in BI-style summaries.
- The dot-path syntax keeps join resolution declarative.
