defmodule Patterns.TimeSeries.T010DailyStatusCounts do
  @moduledoc """
  The number of orders in each status on each day.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :status, :inserted_at],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        status: %{type: :string},
        inserted_at: %{type: :naive_datetime}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for grouped rows, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)
    day = Expr.date_trunc(:day, "inserted_at")

    orders
    |> Selecto.select([
      Expr.as(day, "day_bucket"),
      "status",
      Expr.as(Expr.count("*"), "order_count")
    ])
    |> Selecto.group_by([day, "status"])
    |> Selecto.order_by([{day, :asc}, {"status", :asc}])
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
