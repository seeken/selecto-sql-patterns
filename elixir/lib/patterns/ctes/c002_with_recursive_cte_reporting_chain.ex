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
