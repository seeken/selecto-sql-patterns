# F007 JSON Path Predicate

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-json.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: filtering, jsonb, path, predicates

## Problem

Filter products by requiring a nested JSON path to exist.

## SQL

```sql
SELECT p.name, p.metadata #>> '{warehouse,zone}' AS warehouse_zone
FROM products AS p
WHERE p.metadata -> 'warehouse' ? 'zone'
ORDER BY p.name ASC;
```

## Selecto

```elixir
defmodule Patterns.Filtering.F007JsonPathPredicate do
  @moduledoc """
  Products whose metadata names a warehouse zone.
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
      fields: [:id, :name, :metadata],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}, metadata: %{type: :json}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  def query(session) do
    session
    |> Repo.from(:products)
    |> Repo.select(["name", Expr.as("metadata.warehouse.zone", "warehouse_zone")])
    |> Repo.where({"metadata.warehouse.zone", :exists})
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
|> Selecto.select(["name", "metadata.warehouse.zone"])
|> Selecto.filter(field_exists("metadata.warehouse.zone"))
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name", selecto_root.metadata#>>ARRAY['warehouse', 'zone']
        from products selecto_root
        where (( selecto_root.metadata #> ARRAY['warehouse', 'zone'] IS NOT NULL ))

        order by selecto_root."name" asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `#>>`
- includes keyword: `is not null`
- includes keyword: `where`
- includes keyword: `order by`

## Notes

- `:exists` on a JSON path checks key presence.
- This keeps JSON-structure validation in SQL, not app-side parsing.
