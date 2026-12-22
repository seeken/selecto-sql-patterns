# SO003 Intersect Premium And Active Customers

## Metadata

- Source: SQL Notes for Professionals
- Source URL: http://goalkicker.com/SQLBook/
- Source License: CC BY-SA (Stack Overflow Documentation derivative)
- Dialect: postgres
- Tags: set-operations, intersect

## Problem

Find customers that appear in both premium and active customer sets.

## SQL

```sql
SELECT pc.id, pc.name
FROM premium_customers AS pc
INTERSECT
SELECT ac.id, ac.name
FROM active_customers AS ac;
```

## Selecto

```elixir
defmodule Patterns.SetOperations.So003IntersectPremiumAndActiveCustomers do
  @moduledoc """
  Customers in both the premium and the active list.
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

    Selecto.intersect(premium_customers, active_customers)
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

Selecto.intersect(premium_customers, active_customers)
```

## Selecto Yielded SQL

```sql
(
        select selecto_root.id, selecto_root."name"
        from premium_customers selecto_root)
INTERSECT
(
        select selecto_root.id, selecto_root."name"
        from active_customers selecto_root)
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `intersect`
- includes keyword: `from premium_customers`
- includes keyword: `from active_customers`

## Notes

- `INTERSECT` returns only rows present in both inputs.
- Projection alignment rules match `UNION`/`EXCEPT` requirements.
