# G001 Distance Filter ST_DWithin

## Metadata

- Source: PostGIS Documentation
- Source URL: https://postgis.net/docs/ST_DWithin.html
- Source License: PostgreSQL / PostGIS Documentation License
- Dialect: postgres
- Tags: geospatial, postgis, distance, escape-hatch

## Problem

Filter locations to those within 1000 meters of a reference point.

## SQL

```sql
SELECT l.id, l.name
FROM locations AS l
WHERE ST_DWithin(
  l.geom,
  ST_SetSRID(ST_MakePoint(-73.9857, 40.7484), 4326),
  1000
)
ORDER BY l.id ASC;
```

## Selecto

```elixir
defmodule Patterns.Geospatial.G001DistanceFilterStDwithin do
  @moduledoc """
  Locations within 1000 units of a point.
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
       "ST_DWithin(selecto_root.geom, ST_SetSRID(ST_MakePoint(-73.9857, 40.7484), 4326), 1000)"}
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
   "ST_DWithin(selecto_root.geom, ST_SetSRID(ST_MakePoint(-73.9857, 40.7484), 4326), 1000)"}
)
|> Selecto.order_by(asc("id"))
```

## Selecto Yielded SQL

```sql
select selecto_root.id, selecto_root."name"
        from locations selecto_root
        where (( ST_DWithin(selecto_root.geom, ST_SetSRID(ST_MakePoint(-73.9857, 40.7484), 4326), 1000) ))

        order by selecto_root.id asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `st_dwithin`
- includes keyword: `where`
- includes keyword: `order by`
- includes keyword: `from locations`

## Notes

- This uses an escape-hatch filter because Selecto core does not yet expose first-class spatial predicates.
- Keep geospatial escape-hatch usage small and isolated so future native APIs can replace it cleanly.
