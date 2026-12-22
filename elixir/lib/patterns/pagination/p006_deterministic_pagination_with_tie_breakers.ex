defmodule Patterns.Pagination.P006DeterministicPaginationWithTieBreakers do
  @moduledoc """
  The third page of 20 orders by total, with the id to settle ties.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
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

  # Selecto.Repo has no builder for NULL ordering, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["id", "order_number", "total"])
    |> Selecto.order_by([Expr.desc_nulls_first("total"), {"id", :desc}])
    |> Selecto.limit(20)
    |> Selecto.offset(40)
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
