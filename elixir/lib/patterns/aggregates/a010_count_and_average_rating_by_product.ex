defmodule Patterns.Aggregates.A010CountAndAverageRatingByProduct do
  @moduledoc """
  The number of reviews and the average rating of each product.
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
        fields: [:id, :product_id, :rating],
        redact_fields: [],
        columns: %{
          id: %{type: :integer},
          product_id: %{type: :integer},
          rating: %{type: :integer}
        },
        associations: %{}
      }
    },
    joins: %{reviews: %{type: :left, name: "reviews"}}
  }

  # Selecto.Repo has no builder for grouped rows, so this uses the session's engine.
  def query(session) do
    {:ok, products} = Session.engine(session, :products)

    products
    |> Selecto.select([
      "name",
      Expr.as(Expr.count("reviews.id"), "review_count"),
      Expr.as(Expr.avg("reviews.rating"), "avg_rating")
    ])
    |> Selecto.group_by(["name"])
    |> Selecto.order_by({"name", :asc})
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
