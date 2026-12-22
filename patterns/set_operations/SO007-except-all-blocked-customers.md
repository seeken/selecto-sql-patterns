# SO007 Except All Blocked Customers

## Metadata

- Source: PostgreSQL Tutorial
- Source URL: https://www.postgresql.org/docs/current/tutorial-sql.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: set-operations, except-all, duplicates

## Problem

Return customer rows minus blocked rows while preserving duplicate subtraction behavior.

## SQL

```sql
SELECT c.id, c.name
FROM customers AS c
EXCEPT ALL
SELECT bc.id, bc.name
FROM blocked_customers AS bc;
```

## Selecto

```elixir
defmodule Patterns.SetOperations.So007ExceptAllBlockedCustomers do
  @moduledoc """
  Customer rows less the blocked rows, subtracted one for one.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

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

  domain :blocked_customers, %{
    name: "Blocked customers",
    source: %{
      source_table: "blocked_customers",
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
    {:ok, customers} = Session.engine(session, :customers)
    {:ok, blocked_customers} = Session.engine(session, :blocked_customers)

    customers = Selecto.select(customers, ["id", "name"])
    blocked_customers = Selecto.select(blocked_customers, ["id", "name"])

    Selecto.except(customers, blocked_customers, all: true)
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

all_customers =
  Selecto.configure!(customer_domain(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(["id", "name"])

blocked_customers =
  Selecto.configure!(blocked_customer_domain(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(["id", "name"])

Selecto.except(all_customers, blocked_customers, all: true)
```

## Selecto Yielded SQL

```sql
(
        select selecto_root.id, selecto_root."name"
        from customers selecto_root)
EXCEPT ALL
(
        select selecto_root.id, selecto_root."name"
        from blocked_customers selecto_root)
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `except all`
- includes keyword: `from customers`
- includes keyword: `from blocked_customers`

## Notes

- `all: true` maps to `EXCEPT ALL`.
- Use this when duplicate counts are meaningful in set subtraction workflows.
