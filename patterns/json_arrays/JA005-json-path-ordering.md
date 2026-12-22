# JA005 JSON Path Ordering

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-json.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: jsonb, ordering, json-order-by

## Problem

Sort product rows by a nested JSON path while still selecting scalar columns.

## SQL

```sql
SELECT p.name,
       p.sku,
       p.metadata -> 'warehouse' ->> 'zone' AS warehouse_zone
FROM products AS p
ORDER BY p.metadata -> 'warehouse' ->> 'zone' ASC;
```

## Selecto

```elixir
defmodule Patterns.JsonArrays.Ja005JsonPathOrdering do
  @moduledoc """
  Products sorted by the warehouse zone in their metadata.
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
    |> Repo.select(["name", "sku", Expr.as("metadata.warehouse.zone", "warehouse_zone")])
    |> Repo.order_by("metadata.warehouse.zone")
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
|> Selecto.json_select([json_extract_text("metadata", "$.warehouse.zone", as: "warehouse_zone")])
|> Selecto.json_order_by(json_extract_text("metadata", "$.warehouse.zone", :asc))
```

## Selecto Yielded SQL

```sql
select selecto_root."name", selecto_root.sku, metadata#>>ARRAY['warehouse', 'zone'] AS warehouse_zone
        from products selecto_root
        order by metadata#>>ARRAY['warehouse', 'zone'] asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `->`
- includes keyword: `->>`
- includes keyword: `order by`
- includes keyword: `warehouse`

## Notes

- `json_order_by` keeps JSON extraction out of manual raw SQL sorts.
- You can combine `json_select` and `json_order_by` for display + sorting.
