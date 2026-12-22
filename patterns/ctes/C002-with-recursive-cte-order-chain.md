# C002 With Recursive CTE Reporting Chain

## Metadata

- Source: Structured Query Language (Wikibooks)
- Source URL: https://en.wikibooks.org/wiki/Structured_Query_Language/with_clause
- Source License: CC BY-SA 4.0
- Dialect: postgres
- Tags: cte, recursive, with-recursive, hierarchy

## Problem

List an employee and everyone who reports to them, directly or through other managers.

## SQL

```sql
WITH RECURSIVE reporting_chain (id, first_name, manager_id, depth) AS (
  SELECT e.id, e.first_name, e.manager_id, 1
  FROM employees AS e
  WHERE e.id = 1
  UNION ALL
  SELECT e.id, e.first_name, e.manager_id, rc.depth + 1
  FROM employees AS e
  INNER JOIN reporting_chain AS rc ON rc.id = e.manager_id
  WHERE rc.depth < 10
)
SELECT e.id, rc.first_name, rc.manager_id
FROM employees AS e
INNER JOIN reporting_chain AS rc ON rc.id = e.id
ORDER BY e.id ASC;
```

## Selecto

```elixir
defmodule Patterns.Ctes.C002WithRecursiveCteReportingChain do
  @moduledoc """
  An employee and everyone who reports to them, directly or through others.
  """

  use Selecto.Repo.Registry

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

  # Selecto.Repo has no builder for common table expressions, so this uses the session's engine.
  def query(session) do
    {:ok, employees} = Session.engine(session, :employees)

    employees
    |> Selecto.with_recursive_cte("reporting_chain",
      base_query: fn ->
        employees
        |> Selecto.select(["id", "first_name", "manager_id"])
        |> Selecto.filter({"id", 1})
      end,
      recursive_query: fn _chain ->
        employees
        |> Selecto.select(["id", "first_name", "manager_id"])
        |> Selecto.join(:reporting_chain,
          source: "reporting_chain",
          type: :inner,
          owner_key: :manager_id,
          related_key: :id,
          fields: %{id: %{type: :integer}}
        )
      end,
      columns: ["id", "first_name", "manager_id"],
      max_depth: 10,
      join: [type: :inner, owner_key: :id, related_key: :id, fields: :infer]
    )
    |> Selecto.select(["id", "reporting_chain.first_name", "reporting_chain.manager_id"])
    |> Selecto.order_by({"id", :asc})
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

Selecto.configure!(employee_domain_with_manager_join(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.with_recursive_cte("reporting_chain",
  base_query: fn ->
    Selecto.configure!(employee_domain_with_manager_join(), connection,
      adapter: SelectoDBPostgreSQL.Adapter,
      validate: false
    )
    |> Selecto.select(["id", "first_name", "manager_id"])
    |> Selecto.filter(eq("id", 1))
  end,
  recursive_query: fn _cte_ref ->
    Selecto.configure!(employee_domain_with_manager_join(), connection,
      adapter: SelectoDBPostgreSQL.Adapter,
      validate: false
    )
    |> Selecto.select(["id", "first_name", "manager_id"])
    |> Selecto.join(:reporting_chain,
      source: "reporting_chain",
      type: :inner,
      owner_key: :manager_id,
      related_key: :id,
      fields: %{id: %{type: :integer}}
    )
  end,
  columns: ["id", "first_name", "manager_id"],
  max_depth: 10,
  join: [type: :inner, owner_key: :id, related_key: :id, fields: :infer]
)
|> Selecto.select(["id", "reporting_chain.first_name", "reporting_chain.manager_id"])
|> Selecto.order_by([asc("id")])
```

## Selecto Yielded SQL

```sql
WITH RECURSIVE reporting_chain (id, first_name, manager_id, selecto_depth) AS (

        select cte_reporting_chain.id, cte_reporting_chain.first_name, cte_reporting_chain.manager_id, 1 AS selecto_depth
        from employees cte_reporting_chain
        where (( cte_reporting_chain.id = $1 ))

    UNION ALL

        select cte_reporting_chain.id, cte_reporting_chain.first_name, cte_reporting_chain.manager_id, reporting_chain.selecto_depth + 1
        from employees cte_reporting_chain inner join reporting_chain reporting_chain on reporting_chain.id = cte_reporting_chain.manager_id
        where (( reporting_chain.selecto_depth < 10 ))

)

        select selecto_root.id, reporting_chain.first_name, reporting_chain.manager_id
        from employees selecto_root inner join reporting_chain reporting_chain on reporting_chain.id = selecto_root.id
        order by selecto_root.id asc
```

**Params:** `[1]`

## Expected SQL Shape

- includes keyword: `with recursive`
- includes keyword: `union all`
- includes keyword: `inner join`
- includes keyword: `order by`

## Notes

- The step joins employees to the previous level (`manager_id` to the chain's `id`), so each pass adds the direct reports of the rows found so far. A step that does not join the CTE never recurses.
- `max_depth` guarantees termination: Selecto adds a `selecto_depth` column, 1 in the anchor and one more per level, and stops at level 10 even if the data contains a management cycle.
- Keep `columns` explicit so field inference for joins remains deterministic.
