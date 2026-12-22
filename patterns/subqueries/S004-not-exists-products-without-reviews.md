# S004 Not Exists Products Without Reviews

## Metadata

- Source: SQL Notes for Professionals
- Source URL: http://goalkicker.com/SQLBook/
- Source License: CC BY-SA (Stack Overflow Documentation derivative)
- Dialect: postgres
- Tags: subquery, not-exists, correlated, join-subquery

## Problem

Find products that do not have any review rows.

## SQL

```sql
SELECT p.name
FROM products AS p
WHERE NOT EXISTS (
  SELECT 1
  FROM reviews AS r
  WHERE r.product_id = p.id
)
ORDER BY p.name ASC;
```

## Selecto

```elixir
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
```

## Selecto Expr

```elixir
import Kernel, except: [in: 2, not: 1]
import Selecto.Expr

reviewed_products =
  Selecto.configure!(review_domain(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(["product_id"])
  |> Selecto.group_by(["product_id"])

Selecto.configure!(product_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["name"])
|> Selecto.join_subquery(:reviewed_products, reviewed_products,
  type: :left,
  on: [%{left: "id", right: "product_id"}]
)
|> Selecto.filter(is_null("reviewed_products.product_id"))
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name"
        from products selecto_root left join (
        select subq_root_reviews_reviewed_products.product_id
        from reviews subq_root_reviews_reviewed_products
        group by subq_root_reviews_reviewed_products.product_id
      ) reviewed_products on selecto_root.id = reviewed_products.product_id
        where (( reviewed_products.product_id is null ))

        order by selecto_root."name" asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `left join`
- includes keyword: `is null`
- includes keyword: `order by`

## Notes

- Uses `LEFT JOIN` + `IS NULL` anti-join semantics equivalent to `NOT EXISTS`.
- The grouped subquery ensures one row per reviewed product key.
