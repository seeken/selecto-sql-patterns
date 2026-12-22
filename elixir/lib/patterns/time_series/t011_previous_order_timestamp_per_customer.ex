defmodule Patterns.TimeSeries.T011PreviousOrderTimestampPerCustomer do
  @moduledoc """
  Each order with the time of the same customer's previous order.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :customer_id, :order_number, :inserted_at],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        customer_id: %{type: :integer},
        order_number: %{type: :string},
        inserted_at: %{type: :naive_datetime}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for window functions, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["customer_id", "order_number", "inserted_at"])
    |> Selecto.filter({"customer_id", :not_null})
    |> Selecto.window_function(:lag, ["inserted_at", 1],
      over: [partition_by: ["customer_id"], order_by: [{"inserted_at", :asc}]],
      as: "previous_order_at"
    )
    |> Selecto.order_by([{"customer_id", :asc}, {"inserted_at", :asc}])
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
