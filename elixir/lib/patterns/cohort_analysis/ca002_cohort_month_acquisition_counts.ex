defmodule Patterns.CohortAnalysis.Ca002CohortMonthAcquisitionCounts do
  @moduledoc """
  The number of customers in each monthly cohort.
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
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for grouped rows, so this uses the session's engine.
  def query(session) do
    {:ok, cohorts} = Session.engine(session, :cohorts)
    month = Expr.date_trunc(:month, "cohort_start")

    cohorts
    |> Selecto.select([
      Expr.as(month, "cohort_month"),
      Expr.as(Expr.count("*"), "customer_count")
    ])
    |> Selecto.group_by([month])
    |> Selecto.order_by({month, :asc})
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
