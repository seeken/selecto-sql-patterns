defmodule Patterns.Ctes.C003BatchWithCtesAutoJoin do
  @moduledoc """
  Two CTEs attached and joined in one call.
  """

  use Selecto.Repo.Registry

  alias Selecto.Advanced.CTE
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :customer_id, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        customer_id: %{type: :integer},
        total: %{type: :decimal}
      },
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

    customer_spend =
      CTE.create_cte(
        "customer_spend",
        fn -> Selecto.select(orders, ["customer_id", "total"]) end,
        columns: ["customer_id", "total"]
      )

    orders
    |> Selecto.with_ctes([order_totals, customer_spend], joins: true)
    |> Selecto.select(["order_number", "order_totals.total", "customer_spend.total"])
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
