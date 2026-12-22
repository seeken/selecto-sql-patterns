# JA002 JSON Path Existence And Equality

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-json.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: jsonb, path, exists, equality

## Problem

Return products where a nested metadata path exists and matches a specific value.

## SQL

```sql
SELECT p.name,
       p.metadata #>> '{warehouse,zone}' AS warehouse_zone
FROM products AS p
WHERE p.metadata -> 'warehouse' ? 'zone'
  AND p.metadata #>> '{warehouse,zone}' = 'A1'
ORDER BY p.name ASC;
```

## Selecto

```elixir
defmodule Patterns.JsonArrays.Ja002JsonPathExistenceAndEquality do
  @moduledoc """
  Products stored in warehouse zone A1.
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
    |> Repo.where([{"metadata.warehouse.zone", :exists}, {"metadata.warehouse.zone", "A1"}])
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
|> Selecto.filter(eq("metadata.warehouse.zone", :exists))
|> Selecto.filter(eq("metadata.warehouse.zone", "A1"))
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name", selecto_root.metadata#>>ARRAY['warehouse', 'zone']
        from products selecto_root
        where (( selecto_root.metadata #> ARRAY['warehouse', 'zone'] IS NOT NULL ) and ( selecto_root.metadata#>>ARRAY['warehouse', 'zone'] = $1 ))

        order by selecto_root."name" asc
```

**Params:** `["A1"]`

## Expected SQL Shape

- includes keyword: `#>>`
- includes keyword: `is not null`
- includes keyword: `order by`

## Notes

- Dot notation (`metadata.warehouse.zone`) targets nested JSON paths.
- `:exists` on a JSON path emits a key-existence predicate.
