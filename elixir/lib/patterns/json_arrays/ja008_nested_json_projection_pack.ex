defmodule Patterns.JsonArrays.Ja008NestedJsonProjectionPack do
  @moduledoc """
  Products with two values out of their metadata.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo
  alias Selecto.Repo.Session

  domain :products, %{
    name: "Products",
    source: %{
      source_table: "products",
      primary_key: :id,
      fields: [:id, :name, :sku, :metadata],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        name: %{type: :string},
        sku: %{type: :string},
        metadata: %{type: :json}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  def query(session) do
    session
    |> Repo.from(:products)
    |> Repo.select([
      "name",
      "sku",
      Expr.as("metadata.warehouse.zone", "warehouse_zone"),
      Expr.as("metadata.stock.quantity", "stock_quantity")
    ])
    |> Repo.order_by("name")
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Repo.rows()
  end
end
