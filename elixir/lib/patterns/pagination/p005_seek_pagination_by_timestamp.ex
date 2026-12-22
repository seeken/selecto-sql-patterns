defmodule Patterns.Pagination.P005SeekPaginationByTimestamp do
  @moduledoc """
  The 25 orders after a given time.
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

  def query(session, after_time) do
    session
    |> Repo.from(:orders)
    |> Repo.select(["id", "order_number", "inserted_at", "total"])
    |> Repo.where({"inserted_at", {:>, after_time}})
    |> Repo.order_by(["inserted_at", "id"])
    |> Repo.limit(25)
  end

  def run(adapter, connection, after_time) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query(after_time)
    |> Repo.rows()
  end
end
