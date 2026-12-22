defmodule Patterns.QueryShaping.Q009ViewBackedDomainSource do
  @moduledoc """
  Premium customers read from a database view.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo
  alias Selecto.Repo.Session

  domain :active_customers, %{
    name: "Active customers view",
    source: %{
      source_table: "active_customers_view",
      primary_key: :customer_id,
      fields: [:customer_id, :name, :tier],
      redact_fields: [],
      columns: %{customer_id: %{type: :integer}, name: %{type: :string}, tier: %{type: :string}},
      associations: %{},
      source_kind: :view,
      readonly: true
    },
    schemas: %{},
    joins: %{}
  }

  def query(session) do
    session
    |> Repo.from(:active_customers)
    |> Repo.select(["customer_id", "name", "tier"])
    |> Repo.where(tier: "premium")
    |> Repo.order_by("name")
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Repo.rows()
  end
end
