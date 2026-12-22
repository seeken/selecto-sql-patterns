defmodule Patterns.Ctes.C001WithCteOrderTotals do
  @moduledoc """
  Every order beside the total that a CTE holds for delivered orders.
  """

  use Selecto.Repo.Registry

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

  # Selecto.Repo has no builder for common table expressions, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.with_cte(
      "order_totals",
      fn ->
        orders
        |> Selecto.select(["id", "total"])
        |> Selecto.filter({"status", "delivered"})
      end,
      columns: ["id", "total"],
      join: [owner_key: :id, related_key: :id]
    )
    |> Selecto.select(["order_number", "order_totals.total"])
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
