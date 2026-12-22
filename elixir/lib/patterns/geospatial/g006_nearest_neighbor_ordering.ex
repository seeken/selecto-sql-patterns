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
