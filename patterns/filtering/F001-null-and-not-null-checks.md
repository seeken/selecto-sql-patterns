# F001 Null And Not-Null Checks

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-comparison.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: filtering, null, not-null, predicates

## Problem

Keep only orders that have a related customer row and exclude cancelled/returned statuses.

## SQL

```sql
SELECT o.order_number, c.name, o.status
FROM orders AS o
LEFT JOIN customers AS c ON c.id = o.customer_id
WHERE c.id IS NOT NULL
  AND o.status NOT IN ('cancelled', 'returned')
ORDER BY o.order_number ASC;
```

## Selecto

```elixir
defmodule Patterns.Filtering.F001NullAndNotNullChecks do
  @moduledoc """
  Orders that have a customer and were neither cancelled nor returned.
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

  rim :orders, :customer, domain: :customers, keys: [customer_id: :id]

  def query(session) do
    session
    |> Repo.from(:orders)
    |> Repo.select(["order_number", Expr.as("customer.name", "customer_name"), "status"])
    |> Repo.where([{"customer.id", :not_null}, {"status", {:not_in, ["cancelled", "returned"]}}])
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
|> Selecto.select(["order_number", "customer.name", "status"])
|> Selecto.filter(not_null("customer.id"))
|> Selecto.filter(not_in("status", ["cancelled", "returned"]))
|> Selecto.order_by([asc("order_number")])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, customer."name", selecto_root.status
        from orders selecto_root left join customers customer on customer.id = selecto_root.customer_id
        where (( customer.id is not null ) and ( NOT (selecto_root.status = ANY($1)) ))

        order by selecto_root.order_number asc
```

**Params:** `[["cancelled", "returned"]]`

## Expected SQL Shape

- includes keyword: `is not null`
- includes keyword: `not (`
- includes keyword: `any(`
- includes keyword: `order by`

## Notes

- Use `:not_null` for explicit `IS NOT NULL` checks.
- `{:not_in, list}` compiles to a PostgreSQL-safe `NOT (... = ANY($n))` shape.
