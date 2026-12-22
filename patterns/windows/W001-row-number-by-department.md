# W001 Row Number By Department

## Metadata

- Source: Structured Query Language (Wikibooks)
- Source URL: https://en.wikibooks.org/wiki/Structured_Query_Language/Window_functions
- Source License: CC BY-SA 4.0
- Dialect: postgres
- Tags: windows, row-number, partition, ranking

## Problem

Rank employees by salary within each department.

## SQL

```sql
SELECT
  e.first_name,
  e.department,
  e.salary,
  ROW_NUMBER() OVER (
    PARTITION BY e.department
    ORDER BY e.salary DESC
  ) AS department_salary_rank
FROM employees AS e;
```

## Selecto

```elixir
defmodule Patterns.Windows.W001RowNumberByDepartment do
  @moduledoc """
  Employees numbered by salary within each department.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :employees, %{
    name: "Employees",
    source: %{
      source_table: "employees",
      primary_key: :id,
      fields: [:id, :first_name, :department, :salary],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        first_name: %{type: :string},
        department: %{type: :string},
        salary: %{type: :decimal}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for window functions, so this uses the session's engine.
  def query(session) do
    {:ok, employees} = Session.engine(session, :employees)

    employees
    |> Selecto.select(["first_name", "department", "salary"])
    |> Selecto.window_function(:row_number, [],
      over: [partition_by: ["department"], order_by: [{"salary", :desc}]],
      as: "department_salary_rank"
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

Selecto.configure!(employee_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["first_name", "department", "salary"])
|> Selecto.window_function(:row_number, [],
  over: [partition_by: ["department"], order_by: [desc("salary")]],
  as: "department_salary_rank"
)
```

## Selecto Yielded SQL

```sql
select selecto_root.first_name, selecto_root.department, selecto_root.salary, ROW_NUMBER() OVER (PARTITION BY selecto_root.department ORDER BY selecto_root.salary DESC) AS department_salary_rank
        from employees selecto_root
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `row_number`
- includes keyword: `over`
- includes keyword: `partition by`

## Notes

- Uses the dedicated `Selecto.window_function/4` API.
- Keeps base columns plus analytic output in a single pass.
