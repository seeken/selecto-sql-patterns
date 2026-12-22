# F004 Text Search Predicate

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/textsearch-controls.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: filtering, full-text, text-search

## Problem

Search product names using PostgreSQL full-text query semantics.

## SQL

```sql
SELECT p.name, p.sku
FROM products AS p
WHERE p.name @@ websearch_to_tsquery('wireless charger')
ORDER BY p.name ASC;
```

## Selecto

```elixir
defmodule Patterns.Filtering.F004TextSearchPredicate do
  @moduledoc """
  Products whose name matches a full-text query.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo
  alias Selecto.Repo.Session

  domain :products, %{
    name: "Products",
    source: %{
      source_table: "products",
      primary_key: :id,
      fields: [:id, :name, :sku],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}, sku: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  def query(session) do
    session
    |> Repo.from(:products)
    |> Repo.select(["name", "sku"])
    |> Repo.where({"name", {:text_search, "wireless charger"}})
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
|> Selecto.select(["name", "sku"])
|> Selecto.filter(text_search("name", "wireless charger", []))
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name", selecto_root.sku
        from products selecto_root
        where (( selecto_root."name" @@ websearch_to_tsquery($1) ))

        order by selecto_root."name" asc
```

**Params:** `["wireless charger"]`

## Expected SQL Shape

- includes keyword: `@@ websearch_to_tsquery`
- includes keyword: `where`
- includes keyword: `order by`
- includes keyword: `from products`

## Notes

- `{:text_search, value}` emits a `websearch_to_tsquery` predicate.
- This shape is useful for user-friendly search box behavior.
