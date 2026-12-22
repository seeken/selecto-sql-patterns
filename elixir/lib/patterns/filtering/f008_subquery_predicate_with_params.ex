defmodule Patterns.Filtering.F008SubqueryPredicateWithParams do
  @moduledoc """
  Processing orders of the customers in a given tier.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :customer_id, :status, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        customer_id: %{type: :integer},
        status: %{type: :string},
        total: %{type: :decimal}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  domain :customers, %{
    name: "Customers",
    source: %{
      source_table: "customers",
      primary_key: :id,
      fields: [:id, :tier],
      redact_fields: [],
      columns: %{id: %{type: :integer}, tier: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  def query(session, tier) do
    {:ok, customers} = Session.engine(session, :customers)

    chosen_customers =
      customers
      |> Selecto.select(["id"])
      |> Selecto.filter({"tier", tier})

    session
    |> Repo.from(:orders)
    |> Repo.select(["order_number", "customer_id", "total"])
    |> Repo.where({"customer_id", {:subquery, :in, chosen_customers}})
    |> Repo.where(status: "processing")
    |> Repo.order_by("total", :desc)
  end

  def run(adapter, connection, tier) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query(tier)
    |> Repo.rows()
  end
end
