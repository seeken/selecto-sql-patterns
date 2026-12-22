# JA004 JSON Path Exists Filter

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-json.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: jsonb, path, exists, json-filter

## Problem

Find products that contain a nested stock quantity path in JSON metadata.

## SQL

```sql
SELECT p.name,
       p.metadata -> 'stock' ->> 'quantity' AS stock_quantity
FROM products AS p
WHERE JSONB_PATH_EXISTS(p.metadata, '$.stock.quantity')
ORDER BY p.name ASC;
```

## Selecto

```elixir
defmodule Patterns.JsonArrays.Ja004JsonPathNumericComparison do
  @moduledoc """
  Products whose metadata has a stock quantity.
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
    |> Repo.select(["name", Expr.as("metadata.stock.quantity", "stock_quantity")])
    |> Repo.where({"metadata.stock.quantity", :exists})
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
|> Selecto.select(["name"])
|> Selecto.json_select([json_extract_text("metadata", "$.stock.quantity", as: "stock_quantity")])
|> Selecto.json_filter({:json_path_exists, "metadata", "$.stock.quantity"})
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name", metadata#>>ARRAY['stock', 'quantity'] AS stock_quantity
        from products selecto_root
        where (( selecto_root.metadata #> ARRAY['stock', 'quantity'] IS NOT NULL ))

        order by selecto_root."name" asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `jsonb_path_exists`
- includes keyword: `stock`
- includes keyword: `where`
- includes keyword: `order by`

## Notes

- `json_path_exists` can validate required nested attributes before downstream extraction.
- Pair existence checks with typed comparisons when path values are guaranteed present.
