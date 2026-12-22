defmodule Patterns.Ctes.C005WithCtesJoinsTrue do
  @moduledoc """
  A CTE whose join keys Selecto infers.
  """

  use Selecto.Repo.Registry

  alias Selecto.Advanced.CTE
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

  # Selecto.Repo has no builder for common table expressions, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    order_totals =
      CTE.create_cte("order_totals", fn -> Selecto.select(orders, ["id", "total"]) end,
        columns: ["id", "total"]
      )

    orders
    |> Selecto.with_ctes([order_totals], joins: true)
    |> Selecto.select(["order_number", "order_totals.total"])
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
