defmodule Patterns.Filtering.F004TextSearchPredicate do
  @moduledoc """
  Products whose name matches a full-text query.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo
  alias Selecto.Repo.Session

  domain :products, %{
    name: "Products",
    source: %{
      source_table: "products",
      primary_key: :id,
      fields: [:id, :name, :sku],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}, sku: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  def query(session) do
    session
    |> Repo.from(:products)
    |> Repo.select(["name", "sku"])
    |> Repo.where({"name", {:text_search, "wireless charger"}})
    |> Repo.order_by("name")
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Repo.rows()
  end
end
