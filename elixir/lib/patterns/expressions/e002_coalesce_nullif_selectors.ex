defmodule Patterns.Expressions.E002CoalesceNullifSelectors do
  @moduledoc """
  A fallback for a missing customer name, and NULL in place of one status.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :customer_id, :status],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        customer_id: %{type: :integer},
        status: %{type: :string}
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
      fields: [:id, :name],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  rim :orders, :customer, domain: :customers, keys: [customer_id: :id]

  def query(session) do
    session
    |> Repo.from(:orders)
    |> Repo.select([
      "order_number",
      Expr.as(Expr.coalesce(["customer.name", Expr.lit("Unassigned")]), "customer_name"),
      Expr.as(Expr.nullif("status", Expr.lit("processing")), "non_processing_status")
    ])
    |> Repo.order_by("order_number")
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Repo.rows()
  end
end
