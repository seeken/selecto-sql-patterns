defmodule Patterns.Pagination.P002KeysetPaginationById do
  @moduledoc """
  The 25 orders after a given id.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :total],
      redact_fields: [],
      columns: %{id: %{type: :integer}, order_number: %{type: :string}, total: %{type: :decimal}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  def query(session, after_id) do
    session
    |> Repo.from(:orders)
    |> Repo.select(["id", "order_number", "total"])
    |> Repo.where({"id", {:>, after_id}})
    |> Repo.order_by("id")
    |> Repo.limit(25)
  end

  def run(adapter, connection, after_id) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query(after_id)
    |> Repo.rows()
  end
end
