defmodule Patterns.Aggregates.A002SumDeliveredTotalByCustomer do
  @moduledoc """
  Delivered revenue of each customer.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :customer_id, :status, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        customer_id: %{type: :integer},
        status: %{type: :string},
        total: %{type: :decimal}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for grouped rows, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["customer_id", Expr.as(Expr.sum("total"), "total_spend")])
    |> Selecto.filter({"status", "delivered"})
    |> Selecto.group_by(["customer_id"])
    |> Selecto.order_by(Expr.asc_nulls_last("customer_id"))
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
