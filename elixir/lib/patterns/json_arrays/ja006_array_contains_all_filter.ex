defmodule Patterns.JsonArrays.Ja006ArrayContainsAllFilter do
  @moduledoc """
  Products that carry every one of the given tags.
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
      fields: [:id, :name, :tags],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}, tags: %{type: {:array, :string}}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  def query(session) do
    session
    |> Repo.from(:products)
    |> Repo.select(["name", "tags"])
    |> Repo.where([Expr.array_contains("tags", ["featured", "clearance"])])
    |> Repo.order_by("name")
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Repo.rows()
  end
end
