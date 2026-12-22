defmodule Patterns.Joins.J003JoinSubqueryHighValueOrders do
  @moduledoc """
  Customers joined to their high-value delivered orders.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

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

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :customer_id, :order_number, :status, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        customer_id: %{type: :integer},
        order_number: %{type: :string},
        status: %{type: :string},
        total: %{type: :decimal}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for derived tables, so this uses the session's engine.
  def query(session) do
    {:ok, customers} = Session.engine(session, :customers)
    {:ok, orders} = Session.engine(session, :orders)

    high_value =
      orders
      |> Selecto.select(["customer_id", "order_number", "total"])
      |> Selecto.filter([{"status", "delivered"}, {"total", {:>, 1000}}])

    customers
    |> Selecto.join_subquery(:high_value, high_value,
      type: :inner,
      on: [%{left: "id", right: "customer_id"}]
    )
    |> Selecto.select(["name", "tier", "high_value.order_number", "high_value.total"])
    |> Selecto.order_by({"high_value.total", :desc})
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
