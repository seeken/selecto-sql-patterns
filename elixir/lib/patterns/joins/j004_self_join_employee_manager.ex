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
