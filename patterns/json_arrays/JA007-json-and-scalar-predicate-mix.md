# JA007 JSON And Scalar Predicate Mix

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-json.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: jsonb, mixed-predicates, filtering

## Problem

Filter rows using both a nested JSON path condition and a scalar column predicate.

## SQL

```sql
SELECT p.name, p.sku, p.metadata #>> '{warehouse,zone}' AS warehouse_zone
FROM products AS p
WHERE p.metadata #>> '{warehouse,zone}' = 'A1'
  AND p.active = TRUE
ORDER BY p.name ASC;
```

## Selecto

```elixir
defmodule Patterns.JsonArrays.Ja007JsonAndScalarPredicateMix do
  @moduledoc """
  Active products stored in warehouse zone A1.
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
      fields: [:id, :name, :sku, :active, :metadata],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        name: %{type: :string},
        sku: %{type: :string},
        active: %{type: :boolean},
        metadata: %{type: :json}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  def query(session) do
    session
    |> Repo.from(:products)
    |> Repo.select(["name", "sku", Expr.as("metadata.warehouse.zone", "warehouse_zone")])
    |> Repo.where([{"metadata.warehouse.zone", "A1"}, {"active", true}])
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
|> Selecto.select(["name", "sku", "metadata.warehouse.zone"])
|> Selecto.filter(eq("metadata.warehouse.zone", "A1"))
|> Selecto.filter(eq("active", true))
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name", selecto_root.sku, selecto_root.metadata#>>ARRAY['warehouse', 'zone']
        from products selecto_root
        where (( selecto_root.metadata#>>ARRAY['warehouse', 'zone'] = $1 ) and ( selecto_root.active = $2 ))

        order by selecto_root."name" asc
```

**Params:** `["A1", true]`

## Expected SQL Shape

- includes keyword: `#>>`
- includes keyword: `active`
- includes keyword: `where`
- includes keyword: `order by`

## Notes

- Mixed predicates let JSON attributes and relational flags cooperate naturally.
- Keep JSON-path filters explicit to avoid implicit app-side decoding logic.
