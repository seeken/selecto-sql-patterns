# G004 Bounding Box Prefilter

## Metadata

- Source: PostGIS Documentation
- Source URL: https://postgis.net/docs/ST_MakeEnvelope.html
- Source License: PostgreSQL / PostGIS Documentation License
- Dialect: postgres
- Tags: geospatial, postgis, bounding-box, prefilter, escape-hatch

## Problem

Apply a fast bounding-box prefilter before more expensive spatial checks.

## SQL

```sql
SELECT l.id, l.name
FROM locations AS l
WHERE l.geom && ST_MakeEnvelope(-74.05, 40.68, -73.90, 40.82, 4326)
ORDER BY l.id ASC;
```

## Selecto

```elixir
defmodule Patterns.Geospatial.G004BoundingBoxPrefilter do
  @moduledoc """
  Locations whose bounding box meets an envelope.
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
       "selecto_root.geom && ST_MakeEnvelope(-74.05, 40.68, -73.90, 40.82, 4326)"}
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
  {:raw_sql_filter, "selecto_root.geom && ST_MakeEnvelope(-74.05, 40.68, -73.90, 40.82, 4326)"}
)
|> Selecto.order_by(asc("id"))
```

## Selecto Yielded SQL

```sql
select selecto_root.id, selecto_root."name"
        from locations selecto_root
        where (( selecto_root.geom && ST_MakeEnvelope(-74.05, 40.68, -73.90, 40.82, 4326) ))

        order by selecto_root.id asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `&&`
- includes keyword: `st_makeenvelope`
- includes keyword: `where`
- includes keyword: `from locations`

## Notes

- Bounding-box operators are useful coarse filters for spatial workloads.
- Pair this with precise predicates in follow-up filtering stages when needed.
