# SO001 Union Customer And Vendor Lists

## Metadata

- Source: PostgreSQL Tutorial
- Source URL: https://www.postgresql.org/docs/current/tutorial-sql.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: set-operations, union, cross-source

## Problem

Combine customer and vendor contact rows into one deduplicated result set.

## SQL

```sql
SELECT c.name, c.tier
FROM customers AS c
UNION
SELECT v.name, v.tier
FROM vendors AS v;
```

## Selecto

```elixir
defmodule Patterns.SetOperations.So001UnionCustomerAndVendorLists do
  @moduledoc """
  Customers and vendors in one list without duplicates.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :customers, %{
    name: "Customers",
    source: %{
      source_table: "customers",
      primary_key: :id,
      fields: [:id, :name, :tier],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}, tier: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  domain :vendors, %{
    name: "Vendors",
    source: %{
      source_table: "vendors",
      primary_key: :id,
      fields: [:id, :name, :tier],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}, tier: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for set operations, so this uses the session's engine.
  def query(session) do
    {:ok, customers} = Session.engine(session, :customers)
    {:ok, vendors} = Session.engine(session, :vendors)

    customers = Selecto.select(customers, ["name", "tier"])
    vendors = Selecto.select(vendors, ["name", "tier"])

    Selecto.union(customers, vendors)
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

customers =
  Selecto.configure!(customer_domain(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(["name", "tier"])

vendors =
  Selecto.configure!(vendor_domain(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(["name", "tier"])

Selecto.union(customers, vendors)
```

## Selecto Yielded SQL

```sql
(
        select selecto_root."name", selecto_root.tier
        from customers selecto_root)
UNION
(
        select selecto_root."name", selecto_root.tier
        from vendors selecto_root)
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `union`
- includes keyword: `from customers`
- includes keyword: `from vendors`

## Notes

- `UNION` removes duplicates across the combined result.
- Both sides must project the same number and compatible types of columns.
