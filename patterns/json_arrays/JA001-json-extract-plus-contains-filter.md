# JA001 JSON Extract Plus Contains Filter

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-json.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: jsonb, json-select, json-filter, contains

## Problem

Project a JSON path from product metadata and keep only rows whose metadata contains a target object.

## SQL

```sql
SELECT p.name,
       p.sku,
       p.metadata ->> 'price_band' AS price_band
FROM products AS p
WHERE p.metadata @> '{"price_band":"premium"}'
ORDER BY p.name ASC;
```

## Selecto

```elixir
defmodule Patterns.JsonArrays.Ja001JsonExtractPlusContainsFilter do
  @moduledoc """
  Premium products, found by an object their metadata contains.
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
    |> Repo.select(["name", "sku", Expr.as("metadata.price_band", "price_band")])
    |> Repo.where({"metadata", {:json_contains, %{"price_band" => "premium"}}})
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
|> Selecto.json_select([json_extract_text("metadata", "$.price_band", as: "price_band")])
|> Selecto.json_filter({:json_contains, "metadata", %{"price_band" => "premium"}})
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name", selecto_root.sku, metadata->>'price_band' AS price_band
        from products selecto_root
        where (( selecto_root.metadata @> '{"price_band":"premium"}'::jsonb ))

        order by selecto_root."name" asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `->>`
- includes keyword: `@>`
- includes keyword: `where`
- includes keyword: `order by`

## Notes

- `json_select` keeps extraction logic in the SELECT list.
- `json_filter` with `:json_contains` maps to Postgres `@>` containment.
