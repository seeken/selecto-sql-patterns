# JA003 Array Overlap Filter

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-array.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: array, overlap, filters

## Problem

Filter products to those tagged with any value in a target tag list.

## SQL

```sql
SELECT p.name, p.tags
FROM products AS p
WHERE p.tags && ARRAY['featured', 'clearance']
  AND p.active = TRUE
ORDER BY p.name ASC;
```

## Selecto

```elixir
defmodule Patterns.JsonArrays.Ja003ArrayOverlapFilter do
  @moduledoc """
  Active products that carry any of the given tags.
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

  def query(session) do
    session
    |> Repo.from(:products)
    |> Repo.select(["name", "tags"])
    |> Repo.where([Expr.array_overlap("tags", ["featured", "clearance"]), {"active", true}])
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
|> Selecto.filter(array_overlap("tags", ["featured", "clearance"]))
|> Selecto.filter(eq("active", true))
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name", selecto_root.tags
        from products selecto_root
        where (( selecto_root.tags && $1 ) and ( selecto_root.active = $2 ))

        order by selecto_root."name" asc
```

**Params:** `[["featured", "clearance"], true]`

## Expected SQL Shape

- includes keyword: `&&`
- includes keyword: `where`
- includes keyword: `order by`
- includes keyword: `from products`

## Notes

- `:array_overlap` maps to PostgreSQL `&&`.
- This is useful for feature-flag and faceted-search tag filtering.
