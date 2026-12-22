# F008 Subquery Predicate With Params

## Metadata

- Source: SQL Notes for Professionals
- Source URL: http://goalkicker.com/SQLBook/
- Source License: CC BY-SA (Stack Overflow Documentation derivative)
- Dialect: postgres
- Tags: filtering, subquery, params

## Problem

Apply a parameterized `IN` subquery filter together with a root predicate.

## SQL

```sql
SELECT o.order_number, o.customer_id, o.total
FROM orders AS o
WHERE o.customer_id IN (
  SELECT c.id
  FROM customers AS c
  WHERE c.tier = 'platinum'
)
  AND o.status = 'processing'
ORDER BY o.total DESC;
```

## Selecto

```elixir
defmodule Patterns.Filtering.F008SubqueryPredicateWithParams do
  @moduledoc """
  Processing orders of the customers in a given tier.
  """

  use Selecto.Repo.Registry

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

  def query(session, tier) do
    {:ok, customers} = Session.engine(session, :customers)

    chosen_customers =
      customers
      |> Selecto.select(["id"])
      |> Selecto.filter({"tier", tier})

    session
    |> Repo.from(:orders)
    |> Repo.select(["order_number", "customer_id", "total"])
    |> Repo.where({"customer_id", {:subquery, :in, chosen_customers}})
    |> Repo.where(status: "processing")
    |> Repo.order_by("total", :desc)
  end

  def run(adapter, connection, tier) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query(tier)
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
|> Selecto.select(["order_number", "customer_id", "total"])
|> Selecto.filter(eq("customer_id", {:subquery, :in, customer_id_subquery_by_tier("platinum")}))
|> Selecto.filter(eq("status", "processing"))
|> Selecto.order_by([desc("total")])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, selecto_root.customer_id, selecto_root.total
        from orders selecto_root
        where (( selecto_root.customer_id in (
        select subq_root_customers.id
        from customers subq_root_customers
        where (( subq_root_customers.tier = $1 ))
      ) ) and ( selecto_root.status = $2 ))

        order by selecto_root.total desc
```

**Params:** `["platinum", "processing"]`

## Expected SQL Shape

- includes keyword: ` in (`
- includes keyword: `$1`
- includes keyword: `where`
- includes keyword: `order by`

## Notes

- Uses a constructed Selecto subquery instead of embedding SQL text.
- Combining root and subquery predicates captures common reporting patterns.
