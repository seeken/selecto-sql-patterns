defmodule Patterns.Joins.J005AntiJoinProductsWithoutReviews do
  @moduledoc """
  Products that have no reviews.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo
  alias Selecto.Repo.Session

  domain :products, %{
    name: "Products",
    source: %{
      source_table: "products",
      primary_key: :id,
      fields: [:id, :name],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}},
      associations: %{
        reviews: %{queryable: :reviews, field: :reviews, owner_key: :id, related_key: :product_id}
      }
    },
    schemas: %{
      reviews: %{
        source_table: "reviews",
        primary_key: :id,
        fields: [:id, :product_id],
        redact_fields: [],
        columns: %{id: %{type: :integer}, product_id: %{type: :integer}},
        associations: %{}
      }
    },
    joins: %{reviews: %{type: :left, name: "reviews"}}
  }

  def query(session) do
    session
    |> Repo.from(:products)
    |> Repo.select(["name"])
    |> Repo.where({"reviews.id", nil})
    |> Repo.order_by("name")
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Repo.rows()
  end
end
