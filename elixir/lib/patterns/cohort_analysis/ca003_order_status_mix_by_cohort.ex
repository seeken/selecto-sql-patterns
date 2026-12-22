defmodule Patterns.CohortAnalysis.Ca003OrderStatusMixByCohort do
  @moduledoc """
  The number of orders in each status, by cohort.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo.Session

  domain :cohorts, %{
    name: "First order cohorts",
    source: %{
      source_table: "first_order_cohorts",
      primary_key: :customer_id,
      fields: [:customer_id, :cohort_start],
      redact_fields: [],
      columns: %{customer_id: %{type: :integer}, cohort_start: %{type: :naive_datetime}},
      associations: %{
        orders: %{
          queryable: :orders,
          field: :orders,
          owner_key: :customer_id,
          related_key: :customer_id
        }
      }
    },
    schemas: %{
      orders: %{
        source_table: "orders",
        primary_key: :id,
        fields: [:id, :customer_id, :status],
        redact_fields: [],
        columns: %{
          id: %{type: :integer},
          customer_id: %{type: :integer},
          status: %{type: :string}
        },
        associations: %{}
      }
    },
    joins: %{orders: %{type: :left, name: "orders"}}
  }

  # Selecto.Repo has no builder for grouped rows, so this uses the session's engine.
  def query(session) do
    {:ok, cohorts} = Session.engine(session, :cohorts)

    cohorts
    |> Selecto.select([
      "cohort_start",
      "orders.status",
      Expr.as(Expr.count("orders.id"), "order_count")
    ])
    |> Selecto.group_by(["cohort_start", "orders.status"])
    |> Selecto.order_by([{"cohort_start", :asc}, Expr.asc_nulls_last("orders.status")])
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
