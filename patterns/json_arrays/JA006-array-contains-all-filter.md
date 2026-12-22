# JA006 Array Contains-All Filter

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-array.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: arrays, contains-all, json-arrays

## Problem

Select products whose tag arrays include all required tags.

## SQL

```sql
SELECT p.name, p.tags
FROM products AS p
WHERE p.tags @> ARRAY['featured', 'clearance']
ORDER BY p.name ASC;
```

## Selecto

```elixir
defmodule Patterns.JsonArrays.Ja006ArrayContainsAllFilter do
  @moduledoc """
  Products that carry every one of the given tags.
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
    |> Repo.where([Expr.array_contains("tags", ["featured", "clearance"])])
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
|> Selecto.filter(array_contains("tags", ["featured", "clearance"]))
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name", selecto_root.tags
        from products selecto_root
        where (( selecto_root.tags @> $1 ))

        order by selecto_root."name" asc
```

**Params:** `[["featured", "clearance"]]`

## Expected SQL Shape

- includes keyword: `@>`
- includes keyword: `where`
- includes keyword: `order by`
- includes keyword: `from products`

## Notes

- `:array_contains` maps to PostgreSQL `@>` for contains-all semantics.
- This pattern is useful for strict multi-tag matching.
