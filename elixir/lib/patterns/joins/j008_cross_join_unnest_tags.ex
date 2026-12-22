defmodule Patterns.Joins.J008CrossJoinUnnestTags do
  @moduledoc """
  One row for each tag of each active product.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :products, %{
    name: "Products",
    source: %{
      source_table: "products",
      primary_key: :id,
      fields: [:id, :name, :active, :tags],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        name: %{type: :string},
        active: %{type: :boolean},
        tags: %{type: {:array, :string}}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for array expansion, so this uses the session's engine.
  def query(session) do
    {:ok, products} = Session.engine(session, :products)

    products
    |> Selecto.unnest("tags", as: "product_tag")
    |> Selecto.select(["name", "product_tag"])
    |> Selecto.filter({"active", true})
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
