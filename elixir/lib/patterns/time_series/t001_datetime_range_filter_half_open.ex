defmodule Patterns.TimeSeries.T001DatetimeRangeFilterHalfOpen do
  @moduledoc """
  Orders placed in January 2024.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo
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

  def query(session) do
    session
    |> Repo.from(:orders)
    |> Repo.select(["order_number", "inserted_at", "total"])
    |> Repo.where([
      {"inserted_at", {:>=, ~N[2024-01-01 00:00:00]}},
      {"inserted_at", {:<, ~N[2024-02-01 00:00:00]}}
    ])
    |> Repo.order_by("inserted_at")
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Repo.rows()
  end
end
