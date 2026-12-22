defmodule Patterns.SetOperations.So006IntersectAllPremiumAndActiveCustomers do
  @moduledoc """
  Rows in both the premium and the active list, matched one for one.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :premium_customers, %{
    name: "Premium customers",
    source: %{
      source_table: "premium_customers",
      primary_key: :id,
      fields: [:id, :name],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  domain :active_customers, %{
    name: "Active customers",
    source: %{
      source_table: "active_customers",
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
    {:ok, premium_customers} = Session.engine(session, :premium_customers)
    {:ok, active_customers} = Session.engine(session, :active_customers)

    premium_customers = Selecto.select(premium_customers, ["id", "name"])
    active_customers = Selecto.select(active_customers, ["id", "name"])

    Selecto.intersect(premium_customers, active_customers, all: true)
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
