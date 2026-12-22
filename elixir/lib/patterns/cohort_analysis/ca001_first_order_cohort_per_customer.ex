defmodule Patterns.CohortAnalysis.Ca001FirstOrderCohortPerCustomer do
  @moduledoc """
  The time of each customer's first order.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :customer_id, :inserted_at],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        customer_id: %{type: :integer},
        inserted_at: %{type: :naive_datetime}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for grouped rows, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["customer_id", Expr.as(Expr.min("inserted_at"), "cohort_start")])
    |> Selecto.filter({"customer_id", :not_null})
    |> Selecto.group_by(["customer_id"])
    |> Selecto.order_by({"customer_id", :asc})
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
