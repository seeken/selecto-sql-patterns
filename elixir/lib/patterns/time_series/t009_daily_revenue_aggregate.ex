defmodule Patterns.TimeSeries.T009DailyRevenueAggregate do
  @moduledoc """
  Revenue and the number of orders on each day.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :inserted_at, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        inserted_at: %{type: :naive_datetime},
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
    day = Expr.date_trunc(:day, "inserted_at")

    orders
    |> Selecto.select([
      Expr.as(day, "day_bucket"),
      Expr.as(Expr.sum("total"), "daily_total"),
      Expr.as(Expr.count("*"), "order_count")
    ])
    |> Selecto.group_by([day])
    |> Selecto.order_by({day, :asc})
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
