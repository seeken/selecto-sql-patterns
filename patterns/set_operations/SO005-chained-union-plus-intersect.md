# SO005 Chained Union Plus Intersect

## Metadata

- Source: PostgreSQL Tutorial
- Source URL: https://www.postgresql.org/docs/current/tutorial-sql.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: set-operations, union, intersect, chaining

## Problem

Build a staged set operation: union premium and active customers, then keep only rows that are present in the full customer table.

## SQL

```sql
(
  SELECT pc.id, pc.name
  FROM premium_customers AS pc
  UNION
  SELECT ac.id, ac.name
  FROM active_customers AS ac
)
INTERSECT
SELECT c.id, c.name
FROM customers AS c;
```

## Selecto

```elixir
defmodule Patterns.SetOperations.So005ChainedUnionPlusIntersect do
  @moduledoc """
  Premium or active customers who are also in the customer table.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :premium_customers, %{
    name: "Premium customers",
    source: %{
      source_table: "premium_customers",
      primary_key: :id,
      fields: [:id, :name],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  domain :active_customers, %{
    name: "Active customers",
    source: %{
      source_table: "active_customers",
      primary_key: :id,
      fields: [:id, :name],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}},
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

  # Selecto.Repo has no builder for set operations, so this uses the session's engine.
  def query(session) do
    {:ok, premium_customers} = Session.engine(session, :premium_customers)
    {:ok, active_customers} = Session.engine(session, :active_customers)
    {:ok, customers} = Session.engine(session, :customers)

    premium_customers = Selecto.select(premium_customers, ["id", "name"])
    active_customers = Selecto.select(active_customers, ["id", "name"])
    customers = Selecto.select(customers, ["id", "name"])

    premium_customers
    |> Selecto.union(active_customers)
    |> Selecto.intersect(customers)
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

premium_customers =
  Selecto.configure!(premium_customer_domain(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(["id", "name"])

active_customers =
  Selecto.configure!(active_customer_domain(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(["id", "name"])

all_customers =
  Selecto.configure!(customer_domain(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(["id", "name"])

premium_or_active = Selecto.union(premium_customers, active_customers)
Selecto.intersect(premium_or_active, all_customers)
```

## Selecto Yielded SQL

```sql
((
        select selecto_root.id, selecto_root."name"
        from premium_customers selecto_root)
UNION
(
        select selecto_root.id, selecto_root."name"
        from active_customers selecto_root))
INTERSECT
(
        select selecto_root.id, selecto_root."name"
        from customers selecto_root)
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `union`
- includes keyword: `intersect`
- includes keyword: `from premium_customers`
- includes keyword: `from customers`

## Notes

- Chaining set operators lets you model multi-step set logic without raw SQL.
- Keep projection columns aligned on every branch of the set expression.
