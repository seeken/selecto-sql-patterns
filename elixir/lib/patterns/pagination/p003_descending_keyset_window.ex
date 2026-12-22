defmodule Patterns.Pagination.P003DescendingKeysetWindow do
  @moduledoc """
  The 20 orders before a given id, newest first.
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

  def query(session, before_id) do
    session
    |> Repo.from(:orders)
    |> Repo.select(["id", "order_number", "total"])
    |> Repo.where({"id", {:<, before_id}})
    |> Repo.order_by("id", :desc)
    |> Repo.limit(20)
  end

  def run(adapter, connection, before_id) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query(before_id)
    |> Repo.rows()
  end
end
