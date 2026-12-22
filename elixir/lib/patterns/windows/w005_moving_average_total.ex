defmodule Patterns.Windows.W005MovingAverageTotal do
  @moduledoc """
  The average of the order totals so far.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :total],
      redact_fields: [],
      columns: %{id: %{type: :integer}, total: %{type: :decimal}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for window functions, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["id", "total"])
    |> Selecto.window_function(:avg, ["total"],
      over: [order_by: [{"id", :asc}], frame: {:rows, :unbounded_preceding, :current_row}],
      as: "moving_avg_total"
    )
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
