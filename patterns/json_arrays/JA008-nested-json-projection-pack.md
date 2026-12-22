# JA008 Nested JSON Projection Pack

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-json.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: jsonb, projection, nested-paths

## Problem

Project multiple nested JSON attributes alongside scalar columns.

## SQL

```sql
SELECT p.name,
       p.sku,
       p.metadata -> 'warehouse' ->> 'zone' AS warehouse_zone,
       p.metadata -> 'stock' ->> 'quantity' AS stock_quantity
FROM products AS p
ORDER BY p.name ASC;
```

## Selecto

```elixir
defmodule Patterns.JsonArrays.Ja008NestedJsonProjectionPack do
  @moduledoc """
  Products with two values out of their metadata.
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
      fields: [:id, :name, :sku, :metadata],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        name: %{type: :string},
        sku: %{type: :string},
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
    |> Repo.select([
      "name",
      "sku",
      Expr.as("metadata.warehouse.zone", "warehouse_zone"),
      Expr.as("metadata.stock.quantity", "stock_quantity")
    ])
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
|> Selecto.json_select([
  json_extract_text("metadata", "$.warehouse.zone", as: "warehouse_zone"),
  json_extract_text("metadata", "$.stock.quantity", as: "stock_quantity")
])
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name", selecto_root.sku, metadata#>>ARRAY['warehouse', 'zone'] AS warehouse_zone, metadata#>>ARRAY['stock', 'quantity'] AS stock_quantity
        from products selecto_root
        order by selecto_root."name" asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `->>`
- includes keyword: `warehouse_zone`
- includes keyword: `stock_quantity`
- includes keyword: `order by`

## Notes

- Use `json_select` to centralize nested extraction logic in one place.
- Projection packs are useful for API payload shaping.
