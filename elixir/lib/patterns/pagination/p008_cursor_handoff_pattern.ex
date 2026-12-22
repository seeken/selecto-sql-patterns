defmodule Patterns.Pagination.P008CursorHandoffPattern do
  @moduledoc """
  The 20 orders after a cursor made of a total and an id.
  """

  use Selecto.Repo.Registry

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

  # Selecto.Repo has no builder for OR conditions, so this uses the session's engine.
  def query(session, {total, id}) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["id", "order_number", "total"])
    |> Selecto.filter(
      {:or,
       [
         {"total", {:<, total}},
         {:and, [{"total", total}, {"id", {:<, id}}]}
       ]}
    )
    |> Selecto.order_by([{"total", :desc}, {"id", :desc}])
    |> Selecto.limit(20)
  end

  def run(adapter, connection, cursor) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query(cursor)
    |> Selecto.execute()
  end
end
