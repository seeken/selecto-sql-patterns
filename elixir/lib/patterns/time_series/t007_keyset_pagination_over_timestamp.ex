defmodule Patterns.TimeSeries.T007KeysetPaginationOverTimestamp do
  @moduledoc """
  The 25 orders before a cursor made of a time and an id.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :inserted_at, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        inserted_at: %{type: :naive_datetime},
        total: %{type: :decimal}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for OR conditions, so this uses the session's engine.
  def query(session, {time, id}) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["id", "order_number", "inserted_at", "total"])
    |> Selecto.filter(
      {:or,
       [
         {"inserted_at", {:<, time}},
         {:and, [{"inserted_at", time}, {"id", {:<, id}}]}
       ]}
    )
    |> Selecto.order_by([{"inserted_at", :desc}, {"id", :desc}])
    |> Selecto.limit(25)
  end

  def run(adapter, connection, cursor) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query(cursor)
    |> Selecto.execute()
  end
end
