# G002 Intersects Filter With EXISTS

## Metadata

- Source: PostGIS Documentation
- Source URL: https://postgis.net/docs/ST_Intersects.html
- Source License: PostgreSQL / PostGIS Documentation License
- Dialect: postgres
- Tags: geospatial, postgis, intersects, exists, escape-hatch

## Problem

Return locations that intersect at least one region geometry.

## SQL

```sql
SELECT l.id, l.name
FROM locations AS l
WHERE EXISTS (
  SELECT 1
  FROM regions AS r
  WHERE ST_Intersects(l.geom, r.geom)
)
ORDER BY l.id ASC;
```

## Selecto

```elixir
defmodule Patterns.Geospatial.G002IntersectsFilterWithExists do
  @moduledoc """
  Locations that intersect any region.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :locations, %{
    name: "Locations",
    source: %{
      source_table: "locations",
      primary_key: :id,
      fields: [:id, :name, :geom],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}, geom: %{type: :geometry}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for spatial predicates, so this uses the session's engine.
  def query(session) do
    {:ok, locations} = Session.engine(session, :locations)

    locations
    |> Selecto.select(["id", "name"])
    |> Selecto.filter(
      {:exists, "SELECT 1 FROM regions r WHERE ST_Intersects(selecto_root.geom, r.geom)"}
    )
    |> Selecto.order_by({"id", :asc})
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
```

## Selecto Expr

```elixir
import Kernel, except: [in: 2, not: 1]
import Selecto.Expr

Selecto.configure!(location_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["id", "name"])
|> Selecto.filter(
  {:exists, "SELECT 1 FROM regions r WHERE ST_Intersects(selecto_root.geom, r.geom)"}
)
|> Selecto.order_by(asc("id"))
```

## Selecto Yielded SQL

```sql
select selecto_root.id, selecto_root."name"
        from locations selecto_root
        where (( exists (SELECT 1 FROM regions r WHERE ST_Intersects(selecto_root.geom, r.geom)) ))

        order by selecto_root.id asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `exists (`
- includes keyword: `st_intersects`
- includes keyword: `where`
- includes keyword: `from locations`

## Notes

- `EXISTS` keeps spatial intersection checks correlated without expanding rows.
- Raw `EXISTS` is used intentionally because this correlation uses a non-equi spatial predicate (`ST_Intersects`) against an unjoined table.
- This pattern is compatible with native filters plus a focused spatial escape hatch clause.
