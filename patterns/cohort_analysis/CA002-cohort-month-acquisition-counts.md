# CA002 Cohort Month Acquisition Counts

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-datetime.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: cohort-analysis, acquisition, date-bucket

## Problem

Count how many customers entered each monthly first-order cohort.

## SQL

```sql
SELECT date_trunc('month', c.cohort_start) AS cohort_month,
       COUNT(*) AS customer_count
FROM first_order_cohorts AS c
GROUP BY date_trunc('month', c.cohort_start)
ORDER BY date_trunc('month', c.cohort_start) ASC;
```

## Selecto

```elixir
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
```

## Selecto Expr

```elixir
import Kernel, except: [in: 2, not: 1]
import Selecto.Expr

cohort_month = date_trunc(:month, "cohort_start")

Selecto.configure!(first_order_cohort_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select([as(cohort_month, "cohort_month"), as(count("*"), "customer_count")])
|> Selecto.group_by([cohort_month])
|> Selecto.order_by({cohort_month, :asc})
```

## Selecto Yielded SQL

```sql
select DATE_TRUNC('month', selecto_root.cohort_start), count(*)
        from first_order_cohorts selecto_root
        group by DATE_TRUNC('month', selecto_root.cohort_start)

        order by DATE_TRUNC('month', selecto_root.cohort_start) asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `date_trunc('month'`
- includes keyword: `count`
- includes keyword: `group by`
- includes keyword: `order by`

## Notes

- This pattern assumes a view or subquery has already materialized one row per
  customer cohort.
