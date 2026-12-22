# C007 With Recursive CTE Inline Format

## Metadata

- Source: PostgreSQL Tutorial
- Source URL: https://www.postgresql.org/docs/current/tutorial-sql.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: cte, recursive, inline-format, hierarchy

## Problem

Build a recursive reporting chain using the inline `(base_fn, recursive_fn)` function format.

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
defmodule Patterns.Ctes.C007WithRecursiveCteInlineFormat do
  @moduledoc """
  The reporting chain again, with the two queries given as plain functions.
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
    |> Selecto.with_recursive_cte(
      "reporting_chain",
      fn ->
        employees
        |> Selecto.select(["id", "first_name", "manager_id"])
        |> Selecto.filter({"id", 1})
      end,
      fn _chain ->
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
|> Selecto.with_recursive_cte(
  "reporting_chain",
  fn ->
    Selecto.configure!(employee_domain_with_manager_join(), connection,
      adapter: SelectoDBPostgreSQL.Adapter,
      validate: false
    )
    |> Selecto.select(["id", "first_name", "manager_id"])
    |> Selecto.filter(eq("id", 1))
  end,
  fn _cte_ref ->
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

- Same query as `C002`, with the anchor and step passed as two functions instead of `base_query:` and `recursive_query:`. This is useful when defining recursive queries inline near call sites.
- The step joins employees to the previous level (`manager_id` to the chain's `id`), so each pass adds the direct reports of the rows found so far. A step that does not join the CTE never recurses.
- `max_depth` guarantees termination: Selecto adds a `selecto_depth` column, 1 in the anchor and one more per level, and stops at level 10 even if the data contains a management cycle.
- Keep CTE columns explicit so join field inference is stable.
