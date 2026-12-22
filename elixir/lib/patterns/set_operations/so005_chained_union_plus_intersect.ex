defmodule Patterns.SetOperations.So005ChainedUnionPlusIntersect do
  @moduledoc """
  Premium or active customers who are also in the customer table.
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

  # Selecto.Repo has no builder for set operations, so this uses the session's engine.
  def query(session) do
    {:ok, premium_customers} = Session.engine(session, :premium_customers)
    {:ok, active_customers} = Session.engine(session, :active_customers)
    {:ok, customers} = Session.engine(session, :customers)

    premium_customers = Selecto.select(premium_customers, ["id", "name"])
    active_customers = Selecto.select(active_customers, ["id", "name"])
    customers = Selecto.select(customers, ["id", "name"])

    premium_customers
    |> Selecto.union(active_customers)
    |> Selecto.intersect(customers)
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
