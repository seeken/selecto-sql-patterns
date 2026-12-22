defmodule Patterns.Subqueries.S004NotExistsProductsWithoutReviews do
  @moduledoc """
  Products for which no review exists.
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

  # Selecto.Repo has no builder for NOT EXISTS, so this uses the session's engine.
  def query(session) do
    {:ok, products} = Session.engine(session, :products)

    products
    |> Selecto.select(["name"])
    |> Selecto.filter(Expr.not(Expr.related_exists("reviews", {"id", :not_null})))
    |> Selecto.order_by({"name", :asc})
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
