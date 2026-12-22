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
