# SO006 Intersect All Premium And Active Customers

## Metadata

- Source: PostgreSQL Tutorial
- Source URL: https://www.postgresql.org/docs/current/tutorial-sql.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: set-operations, intersect-all, duplicates

## Problem

Find rows that appear in both premium and active customer sets while preserving duplicate intersections.

## SQL

```sql
SELECT pc.id, pc.name
FROM premium_customers AS pc
INTERSECT ALL
SELECT ac.id, ac.name
FROM active_customers AS ac;
```

## Selecto

```elixir
defmodule Patterns.SetOperations.So006IntersectAllPremiumAndActiveCustomers do
  @moduledoc """
  Rows in both the premium and the active list, matched one for one.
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

  # Selecto.Repo has no builder for set operations, so this uses the session's engine.
  def query(session) do
    {:ok, premium_customers} = Session.engine(session, :premium_customers)
    {:ok, active_customers} = Session.engine(session, :active_customers)

    premium_customers = Selecto.select(premium_customers, ["id", "name"])
    active_customers = Selecto.select(active_customers, ["id", "name"])

    Selecto.intersect(premium_customers, active_customers, all: true)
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

Selecto.intersect(premium_customers, active_customers, all: true)
```

## Selecto Yielded SQL

```sql
(
        select selecto_root.id, selecto_root."name"
        from premium_customers selecto_root)
INTERSECT ALL
(
        select selecto_root.id, selecto_root."name"
        from active_customers selecto_root)
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `intersect all`
- includes keyword: `from premium_customers`
- includes keyword: `from active_customers`

## Notes

- `all: true` maps to `INTERSECT ALL`.
- This shape is useful when source sets may contain duplicates and multiset semantics matter.
