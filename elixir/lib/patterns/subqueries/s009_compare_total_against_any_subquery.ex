defmodule Patterns.Subqueries.S009CompareTotalAgainstAnySubquery do
  @moduledoc """
  Orders smaller than at least one delivered order.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :status, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        status: %{type: :string},
        total: %{type: :decimal}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    delivered_totals =
      orders
      |> Selecto.select(["total"])
      |> Selecto.filter({"status", "delivered"})

    session
    |> Repo.from(:orders)
    |> Repo.select(["order_number", "status", "total"])
    |> Repo.where({"total", :<, {:subquery, :any, delivered_totals}})
    |> Repo.order_by("total", :asc)
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Repo.rows()
  end
end
