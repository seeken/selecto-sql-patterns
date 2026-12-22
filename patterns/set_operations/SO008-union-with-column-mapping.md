# SO008 Union With Column Mapping

## Metadata

- Source: PostgreSQL Tutorial
- Source URL: https://www.postgresql.org/docs/current/tutorial-sql.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: set-operations, union, column-mapping

## Problem

Union customer and vendor-contact lists when equivalent columns use different names.

## SQL

```sql
SELECT c.name, c.tier
FROM customers AS c
UNION
SELECT vc.company_name, vc.segment
FROM vendor_contacts AS vc;
```

## Selecto

```elixir
defmodule Patterns.SetOperations.So008UnionWithColumnMapping do
  @moduledoc """
  Customers and vendor contacts in one list, although their columns have other names.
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

  domain :vendor_contacts, %{
    name: "Vendor contacts",
    source: %{
      source_table: "vendor_contacts",
      primary_key: :id,
      fields: [:id, :company_name, :segment],
      redact_fields: [],
      columns: %{id: %{type: :integer}, company_name: %{type: :string}, segment: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for set operations, so this uses the session's engine.
  def query(session) do
    {:ok, customers} = Session.engine(session, :customers)
    {:ok, vendor_contacts} = Session.engine(session, :vendor_contacts)

    customers = Selecto.select(customers, ["name", "tier"])
    vendor_contacts = Selecto.select(vendor_contacts, ["company_name", "segment"])

    Selecto.union(customers, vendor_contacts,
      column_mapping: [{"name", "company_name"}, {"tier", "segment"}]
    )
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

vendor_contacts =
  Selecto.configure!(vendor_contact_domain(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(["company_name", "segment"])

Selecto.union(customers, vendor_contacts,
  column_mapping: [eq("name", "company_name"), eq("tier", "segment")]
)
```

## Selecto Yielded SQL

```sql
(
        select selecto_root."name", selecto_root.tier
        from customers selecto_root)
UNION
(
        select selecto_root.company_name, selecto_root.segment
        from vendor_contacts selecto_root)
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `union`
- includes keyword: `from customers`
- includes keyword: `from vendor_contacts`

## Notes

- `column_mapping` documents equivalent columns across schemas for compatibility checks.
- Set operations still require compatible projection counts and types on both sides.
