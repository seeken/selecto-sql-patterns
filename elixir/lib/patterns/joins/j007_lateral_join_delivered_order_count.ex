defmodule Patterns.Joins.J007LateralJoinDeliveredOrderCount do
  @moduledoc """
  Every product beside the number of delivered orders.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo.Session

  domain :products, %{
    name: "Products",
    source: %{
      source_table: "products",
      primary_key: :id,
      fields: [:id, :name],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :status],
      redact_fields: [],
      columns: %{id: %{type: :integer}, status: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for lateral joins, so this uses the session's engine.
  def query(session) do
    {:ok, products} = Session.engine(session, :products)
    {:ok, orders} = Session.engine(session, :orders)

    delivered =
      orders
      |> Selecto.select([Expr.as(Expr.count("*"), "delivered_order_count")])
      |> Selecto.filter({"status", "delivered"})

    products
    |> Selecto.lateral_join(:left, fn _products -> delivered end, "delivered",
      preserve_projection_aliases: true
    )
    |> Selecto.select([
      "name",
      Expr.as(
        Expr.lateral_field("delivered", "delivered_order_count"),
        "delivered_order_count"
      )
    ])
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
