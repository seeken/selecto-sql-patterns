# G006 Nearest-Neighbor Ordering

## Metadata

- Source: PostGIS Documentation
- Source URL: https://postgis.net/docs/ST_Distance.html
- Source License: PostgreSQL / PostGIS Documentation License
- Dialect: postgres
- Tags: geospatial, postgis, distance, ordering, escape-hatch

## Problem

Order locations by distance to a reference point.

## SQL

```sql
SELECT l.id,
       l.name,
       ST_Distance(l.geom, ST_SetSRID(ST_MakePoint(-73.9857, 40.7484), 4326)) AS distance
FROM locations AS l
ORDER BY ST_Distance(l.geom, ST_SetSRID(ST_MakePoint(-73.9857, 40.7484), 4326)) ASC
LIMIT 10;
```

## Selecto

```elixir
defmodule Patterns.Geospatial.G006NearestNeighborOrdering do
  @moduledoc """
  The ten locations nearest to a point.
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

  # Selecto.Repo has no builder for spatial functions, so this uses the session's engine.
  def query(session) do
    {:ok, locations} = Session.engine(session, :locations)

    distance =
      {:raw_sql,
       "ST_Distance(selecto_root.geom, ST_SetSRID(ST_MakePoint(-73.9857, 40.7484), 4326))"}

    locations
    |> Selecto.select(["id", "name", {:field, distance, "distance"}])
    |> Selecto.order_by({distance, :asc})
    |> Selecto.limit(10)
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

distance_expr =
  "ST_Distance(selecto_root.geom, ST_SetSRID(ST_MakePoint(-73.9857, 40.7484), 4326))"

Selecto.configure!(location_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["id", "name", as({:raw_sql, distance_expr}, "distance")])
|> Selecto.order_by({{:raw_sql, distance_expr}, :asc})
|> Selecto.limit(10)
```

## Selecto Yielded SQL

```sql
select selecto_root.id, selecto_root."name", ST_Distance(selecto_root.geom, ST_SetSRID(ST_MakePoint(-73.9857, 40.7484), 4326))
        from locations selecto_root
        order by ST_Distance(selecto_root.geom, ST_SetSRID(ST_MakePoint(-73.9857, 40.7484), 4326)) asc

        limit 10
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `st_distance`
- includes keyword: `order by`
- includes keyword: `limit`
- includes keyword: `from locations`

## Notes

- Nearest-neighbor ordering is foundational for location search.
- Keep distance expression centralized to avoid drift between select and sort.
