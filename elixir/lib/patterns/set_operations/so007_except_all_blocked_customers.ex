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
