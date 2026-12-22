# A010 Count And Average Rating By Product

## Metadata

- Source: PostgreSQL Tutorial
- Source URL: https://www.postgresql.org/docs/current/tutorial-agg.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: aggregates, count, avg, joins

## Problem

Aggregate product review counts and average rating per product name.

## SQL

```sql
SELECT p.name, COUNT(r.id) AS review_count, AVG(r.rating) AS avg_rating
FROM products AS p
LEFT JOIN reviews AS r ON r.product_id = p.id
GROUP BY p.name
ORDER BY p.name ASC;
```

## Selecto

```elixir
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
```

## Selecto Expr

```elixir
import Kernel, except: [in: 2, not: 1]
import Selecto.Expr

Selecto.configure!(product_domain_with_reviews_join(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["name", count("reviews.id"), as(avg("reviews.rating"), "avg_rating")])
|> Selecto.group_by(["name"])
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name", COUNT(reviews.id), AVG(reviews.rating)
        from products selecto_root left join reviews reviews on reviews.product_id = selecto_root.id
        group by selecto_root."name"

        order by selecto_root."name" asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `count`
- includes keyword: `avg`
- includes keyword: `group by`

## Notes

- Combining count and average gives both coverage and quality signals.
- Left join preserves products that have no reviews yet.
