defmodule Patterns.Aggregates.A005SumTotalByCustomerTier do
  @moduledoc """
  The order total of each customer tier.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :customer_id, :total],
      redact_fields: [],
      columns: %{id: %{type: :integer}, customer_id: %{type: :integer}, total: %{type: :decimal}},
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

  rim :orders, :customer, domain: :customers, keys: [customer_id: :id]

  # Selecto.Repo has no builder for grouped rows, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["customer.tier", Expr.as(Expr.sum("total"), "tier_total")])
    |> Selecto.group_by(["customer.tier"])
    |> Selecto.order_by(Expr.asc_nulls_last("customer.tier"))
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
