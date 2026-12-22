defmodule Patterns.Joins.J011InnerJoinCustomerTierFilter do
  @moduledoc """
  Orders joined to a subquery of the gold customers.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :customer_id, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        customer_id: %{type: :integer},
        total: %{type: :decimal}
      },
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
      fields: [:id, :name, :tier],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}, tier: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for derived tables, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)
    {:ok, customers} = Session.engine(session, :customers)

    gold =
      customers
      |> Selecto.select(["id", "name", "tier"])
      |> Selecto.filter({"tier", "gold"})

    orders
    |> Selecto.join_subquery(:gold, gold,
      type: :inner,
      on: [%{left: "customer_id", right: "id"}]
    )
    |> Selecto.select(["order_number", "gold.name", "total"])
    |> Selecto.order_by({"order_number", :asc})
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
