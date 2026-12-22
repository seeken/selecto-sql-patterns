defmodule Patterns.CohortAnalysis.Ca004OrderSequenceWithinCohort do
  @moduledoc """
  Each customer's orders numbered from the first.
  """

  use Selecto.Repo.Registry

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
        fields: [:id, :customer_id, :order_number, :inserted_at],
        redact_fields: [],
        columns: %{
          id: %{type: :integer},
          customer_id: %{type: :integer},
          order_number: %{type: :string},
          inserted_at: %{type: :naive_datetime}
        },
        associations: %{}
      }
    },
    joins: %{orders: %{type: :left, name: "orders"}}
  }

  # Selecto.Repo has no builder for window functions, so this uses the session's engine.
  def query(session) do
    {:ok, cohorts} = Session.engine(session, :cohorts)

    cohorts
    |> Selecto.select([
      "customer_id",
      "cohort_start",
      "orders.order_number",
      "orders.inserted_at"
    ])
    |> Selecto.window_function(:row_number, [],
      over: [partition_by: ["customer_id"], order_by: [{"orders.inserted_at", :asc}]],
      as: "cohort_order_number"
    )
    |> Selecto.order_by([{"customer_id", :asc}, {"orders.inserted_at", :asc}])
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
