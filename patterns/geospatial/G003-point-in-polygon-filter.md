# G003 Point In Polygon Filter

## Metadata

- Source: PostGIS Documentation
- Source URL: https://postgis.net/docs/ST_Contains.html
- Source License: PostgreSQL / PostGIS Documentation License
- Dialect: postgres
- Tags: geospatial, postgis, contains, polygon, escape-hatch

## Problem

Keep only locations whose geometry lies within a polygon boundary.

## SQL

```sql
SELECT l.id, l.name
FROM locations AS l
WHERE ST_Contains(
  ST_GeomFromText('POLYGON((-74.02 40.70, -73.95 40.70, -73.95 40.78, -74.02 40.78, -74.02 40.70))', 4326),
  l.geom
)
ORDER BY l.id ASC;
```

## Selecto

```elixir
defmodule Patterns.Geospatial.G003PointInPolygonFilter do
  @moduledoc """
  Locations inside a polygon.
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
      {:raw_sql_filter,
       "ST_Contains(ST_GeomFromText('POLYGON((-74.02 40.70, -73.95 40.70, -73.95 40.78, " <>
         "-74.02 40.78, -74.02 40.70))', 4326), selecto_root.geom)"}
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
  {:raw_sql_filter,
   "ST_Contains(ST_GeomFromText('POLYGON((-74.02 40.70, -73.95 40.70, -73.95 40.78, -74.02 40.78, -74.02 40.70))', 4326), selecto_root.geom)"}
)
|> Selecto.order_by(asc("id"))
```

## Selecto Yielded SQL

```sql
select selecto_root.id, selecto_root."name"
        from locations selecto_root
        where (( ST_Contains(ST_GeomFromText('POLYGON((-74.02 40.70, -73.95 40.70, -73.95 40.78, -74.02 40.78, -74.02 40.70))', 4326), selecto_root.geom) ))

        order by selecto_root.id asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `st_contains`
- includes keyword: `st_geomfromtext`
- includes keyword: `where`
- includes keyword: `from locations`

## Notes

- This shape uses a raw SQL filter while first-class spatial predicates are still external.
- Keep polygon literals and SRID explicit in documentation examples.
