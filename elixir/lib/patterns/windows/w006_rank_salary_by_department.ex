defmodule Patterns.Windows.W006RankSalaryByDepartment do
  @moduledoc """
  Employees ranked by salary within each department, with equal ranks for equal salaries.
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
    |> Selecto.window_function(:rank, [],
      over: [partition_by: ["department"], order_by: [{"salary", :desc}]],
      as: "department_rank"
    )
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
