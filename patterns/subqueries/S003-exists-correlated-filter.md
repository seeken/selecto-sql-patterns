# S003 Exists Correlated Filter

## Metadata

- Source: SQL Notes for Professionals
- Source URL: http://goalkicker.com/SQLBook/
- Source License: CC BY-SA (Stack Overflow Documentation derivative)
- Dialect: postgres
- Tags: subquery, exists, correlated, filtering

## Problem

Return orders only when a matching gold-tier customer exists.

## SQL

```sql
SELECT o.order_number, o.status, o.total
FROM orders AS o
WHERE EXISTS (
  SELECT 1
  FROM customers AS c
  WHERE c.id = o.customer_id
    AND c.tier = 'gold'
)
ORDER BY o.total DESC;
```

## Selecto

```elixir
defmodule Patterns.Subqueries.S003ExistsCorrelatedFilter do
  @moduledoc """
  Orders whose customer is in the gold tier.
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
      fields: [:id, :order_number, :customer_id, :status, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        customer_id: %{type: :integer},
        status: %{type: :string},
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
      fields: [:id, :tier],
      redact_fields: [],
      columns: %{id: %{type: :integer}, tier: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  rim :orders, :customer, domain: :customers, keys: [customer_id: :id]

  def query(session) do
    session
    |> Repo.from(:orders)
    |> Repo.select(["order_number", "status", "total"])
    |> Repo.where([Expr.related_exists("customer", {"tier", "gold"})])
    |> Repo.order_by("total", :desc)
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
|> Selecto.select(["order_number", "status", "total"])
|> Selecto.filter(related_exists("customer", eq("tier", "gold")))
|> Selecto.order_by([desc("total")])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, selecto_root.status, selecto_root.total
        from orders selecto_root
        where (( EXISTS (
        select 1
        from customers selecto_rr_1
        where (( selecto_rr_1.tier = $1 ) and ( selecto_rr_1.id = selecto_root.customer_id ))
      ) ))

        order by selecto_root.total desc
```

**Params:** `["gold"]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `exists (`
- includes keyword: `from customers`
- includes keyword: `order by`

## Notes

- `related_exists` follows the domain's declared `customer` association, which supplies the correlation.
- The condition is resolved on the associated table and its value is bound.
- The association's tenant and field rules apply; an `{:exists, "SELECT ..."}` filter written by hand has none.
