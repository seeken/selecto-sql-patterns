defmodule Patterns.Expressions.E004RollupGroupingHelper do
  @moduledoc """
  Order counts by tier and status, with a subtotal for each tier and a grand total.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :customer_id, :status],
      redact_fields: [],
      columns: %{id: %{type: :integer}, customer_id: %{type: :integer}, status: %{type: :string}},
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

  # Selecto.Repo has no builder for ROLLUP, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["customer.tier", "status", Expr.as(Expr.count("*"), "order_count")])
    |> Selecto.group_by([{:rollup, ["customer.tier", "status"]}])
    |> Selecto.order_by([{"customer.tier", :asc}, {"status", :asc}])
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
