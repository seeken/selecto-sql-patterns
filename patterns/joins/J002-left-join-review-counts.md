# J002 Left Join Review Counts

## Metadata

- Source: PostgreSQL Exercises
- Source URL: https://github.com/AlisdairO/pgexercises
- Source License: BSD-style
- Dialect: postgres
- Tags: joins, left-join, aggregates, group-by

## Problem

List all products and how many reviews each product has, including products with no reviews.

## SQL

```sql
SELECT p.name, COUNT(r.id) AS review_count
FROM products AS p
LEFT JOIN reviews AS r ON r.product_id = p.id
GROUP BY p.name
ORDER BY p.name ASC;
```

## Selecto

Shared domain configuration: [Join Domain Configuration](./DOMAIN_CONFIGURATION.md).

```elixir
defmodule Patterns.Joins.J002LeftJoinReviewCounts do
  @moduledoc """
  Every product with its number of reviews, zero included.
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

  # Selecto.Repo has no builder for grouped rows, so this uses the session's engine.
  def query(session) do
    {:ok, products} = Session.engine(session, :products)

    products
    |> Selecto.select(["name", Expr.as(Expr.count("reviews.id"), "review_count")])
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
|> Selecto.select(["name", count("reviews.id")])
|> Selecto.group_by(["name"])
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name", COUNT(reviews.id)
        from products selecto_root left join reviews reviews on reviews.product_id = selecto_root.id
        group by selecto_root."name"

        order by selecto_root."name" asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `left join`
- includes keyword: `count`
- includes keyword: `group by`

## Notes

- Uses `LEFT JOIN` so products with zero related rows still appear.
- Join definition is domain-configured and reused by multiple join examples.
- Count targets joined key (`reviews.id`) to avoid counting all rows blindly.

## References

- [Join Domain Configuration](./DOMAIN_CONFIGURATION.md)
