# G007 Geometry Aggregation And Grouping

## Metadata

- Source: PostGIS Documentation
- Source URL: https://postgis.net/docs/ST_GeometryType.html
- Source License: PostgreSQL / PostGIS Documentation License
- Dialect: postgres
- Tags: geospatial, postgis, grouping, aggregation, escape-hatch

## Problem

Group spatial rows by geometry type and count each group.

## SQL

```sql
SELECT ST_GeometryType(l.geom) AS geom_type,
       COUNT(*) AS location_count
FROM locations AS l
GROUP BY ST_GeometryType(l.geom)
ORDER BY ST_GeometryType(l.geom) ASC;
```

## Selecto

```elixir
defmodule Patterns.Geospatial.G007GeometryAggregationAndGrouping do
  @moduledoc """
  The number of locations of each geometry type.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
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
    geometry_type = {:raw_sql, "ST_GeometryType(selecto_root.geom)"}

    locations
    |> Selecto.select([
      {:field, geometry_type, "geom_type"},
      Expr.as(Expr.count("*"), "location_count")
    ])
    |> Selecto.group_by([geometry_type])
    |> Selecto.order_by({geometry_type, :asc})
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

geom_type_expr = "ST_GeometryType(selecto_root.geom)"

Selecto.configure!(location_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select([as({:raw_sql, geom_type_expr}, "geom_type"), count: "*"])
|> Selecto.group_by(raw_sql: geom_type_expr)
|> Selecto.order_by({{:raw_sql, geom_type_expr}, :asc})
```

## Selecto Yielded SQL

```sql
select ST_GeometryType(selecto_root.geom), count(*)
        from locations selecto_root
        group by ST_GeometryType(selecto_root.geom)

        order by ST_GeometryType(selecto_root.geom) asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `st_geometrytype`
- includes keyword: `count`
- includes keyword: `group by`
- includes keyword: `order by`

## Notes

- Geometry-type grouping is useful for data quality and schema profiling.
- Raw SQL field expressions can still participate in aggregate flows.
