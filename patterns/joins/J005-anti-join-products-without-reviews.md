# J005 Anti Join Products Without Reviews

## Metadata

- Source: PostgreSQL Exercises
- Source URL: https://github.com/AlisdairO/pgexercises
- Source License: BSD-style
- Dialect: postgres
- Tags: joins, anti-join, left-join, is-null

## Problem

Find products that have no related reviews.

## SQL

```sql
SELECT p.name
FROM products AS p
LEFT JOIN reviews AS r ON r.product_id = p.id
WHERE r.id IS NULL
ORDER BY p.name ASC;
```

## Selecto

Shared domain configuration: [Join Domain Configuration](./DOMAIN_CONFIGURATION.md).

```elixir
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
```

## Selecto Expr

```elixir
import Kernel, except: [in: 2, not: 1]
import Selecto.Expr

Selecto.configure!(product_domain_with_reviews_join(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["name"])
|> Selecto.filter(is_null("reviews.id"))
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name"
        from products selecto_root left join reviews reviews on reviews.product_id = selecto_root.id
        where (( reviews.id is null ))

        order by selecto_root."name" asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `left join`
- includes keyword: `is null`
- includes keyword: `order by`

## Notes

- Anti-join is modeled with `LEFT JOIN` plus `IS NULL` filter.
- Uses the same domain-configured `reviews` join as J002.
- This pattern is useful for orphan detection and completeness checks.

## References

- [Join Domain Configuration](./DOMAIN_CONFIGURATION.md)
