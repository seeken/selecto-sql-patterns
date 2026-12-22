# J004 Self Join Employee Manager

## Metadata

- Source: Database Design - 2nd Edition
- Source URL: https://opentextbc.ca/dbdesign01/
- Source License: CC BY 4.0
- Dialect: postgres
- Tags: joins, self-join, hierarchy, left-join

## Problem

Show each employee with their manager name using a self-join style pattern.

## SQL

```sql
SELECT e.first_name AS employee_name, m.first_name AS manager_name
FROM employees AS e
LEFT JOIN employees AS m ON e.manager_id = m.id
ORDER BY e.first_name ASC;
```

## Selecto

Shared domain configuration: [Join Domain Configuration](./DOMAIN_CONFIGURATION.md).

```elixir
defmodule Patterns.Joins.J004SelfJoinEmployeeManager do
  @moduledoc """
  Each employee with the name of their manager.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo
  alias Selecto.Repo.Session

  domain :employees, %{
    name: "Employees",
    source: %{
      source_table: "employees",
      primary_key: :id,
      fields: [:id, :first_name, :manager_id],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        first_name: %{type: :string},
        manager_id: %{type: :integer}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  domain :managers, %{
    name: "Employees",
    source: %{
      source_table: "employees",
      primary_key: :id,
      fields: [:id, :first_name],
      redact_fields: [],
      columns: %{id: %{type: :integer}, first_name: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  rim :employees, :manager, domain: :managers, keys: [manager_id: :id]

  def query(session) do
    session
    |> Repo.from(:employees)
    |> Repo.select([
      Expr.as("first_name", "employee_name"),
      Expr.as("manager.first_name", "manager_name")
    ])
    |> Repo.order_by("first_name")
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

Selecto.configure!(employee_domain_with_manager_join(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["first_name", "manager.first_name"])
|> Selecto.order_by([asc("first_name")])
```

## Selecto Yielded SQL

```sql
select selecto_root.first_name, manager.first_name
        from employees selecto_root left join employees manager on manager.id = selecto_root.manager_id
        order by selecto_root.first_name asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `left join`
- includes keyword: `on`
- includes keyword: `order by`

## Notes

- Uses a domain-configured self-join (`manager`) against the same physical table.
- The join alias (`manager`) keeps the selected fields unambiguous.

## References

- [Join Domain Configuration](./DOMAIN_CONFIGURATION.md)
