# E002 Coalesce Nullif Selectors

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-conditional.html
- Source License: PostgreSQL License
- Dialect: ansi
- Tags: expressions, coalesce, nullif, null-handling

## Problem

Display a fallback customer name and suppress one status value from reporting
output without filtering rows away.

## SQL

```sql
SELECT o.order_number,
       COALESCE(c.name, 'Unassigned') AS customer_name,
       NULLIF(o.status, 'processing') AS non_processing_status
FROM orders AS o
LEFT JOIN customers AS c ON c.id = o.customer_id
ORDER BY o.order_number ASC;
```

## Selecto

```elixir
defmodule Patterns.Expressions.E002CoalesceNullifSelectors do
  @moduledoc """
  A fallback for a missing customer name, and NULL in place of one status.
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
    |> Repo.select([
      "order_number",
      Expr.as(Expr.coalesce(["customer.name", Expr.lit("Unassigned")]), "customer_name"),
      Expr.as(Expr.nullif("status", Expr.lit("processing")), "non_processing_status")
    ])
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
|> Selecto.select([
  "order_number",
  as(coalesce(["customer.name", lit("Unassigned")]), "customer_name"),
  as({:nullif, ["status", lit("processing")]}, "non_processing_status")
])
|> Selecto.order_by([asc("order_number")])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, coalesce( customer."name", 'Unassigned' ), nullif( selecto_root.status, 'processing' )
        from orders selecto_root left join customers customer on customer.id = selecto_root.customer_id
        order by selecto_root.order_number asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `coalesce`
- includes keyword: `nullif`
- includes keyword: `left join`
- includes keyword: `order by`

## Notes

- `COALESCE` is useful for presentation fallbacks after an outer join.
- `NULLIF` is a projection helper; it should not be confused with a filter.
