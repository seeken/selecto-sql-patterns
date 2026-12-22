# F006 Array Membership Filter

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-array.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: filtering, arrays, membership

## Problem

Return products whose tags contain a required membership token.

## SQL

```sql
SELECT p.name, p.tags
FROM products AS p
WHERE p.tags @> ARRAY['featured']
ORDER BY p.name ASC;
```

## Selecto

```elixir
defmodule Patterns.Filtering.F006ArrayMembershipFilter do
  @moduledoc """
  Products that carry the tag "featured".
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
      fields: [:id, :name, :tags],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}, tags: %{type: {:array, :string}}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  def query(session) do
    session
    |> Repo.from(:products)
    |> Repo.select(["name", "tags"])
    |> Repo.where([Expr.array_contains("tags", ["featured"])])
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

Selecto.configure!(product_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["name", "tags"])
|> Selecto.filter(array_contains("tags", ["featured"]))
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name", selecto_root.tags
        from products selecto_root
        where (( selecto_root.tags @> $1 ))

        order by selecto_root."name" asc
```

**Params:** `[["featured"]]`

## Expected SQL Shape

- includes keyword: `@>`
- includes keyword: `where`
- includes keyword: `order by`
- includes keyword: `from products`

## Notes

- `:array_contains` checks whether a row's array includes all required members.
- This is useful for capability flags and taxonomy filters.
