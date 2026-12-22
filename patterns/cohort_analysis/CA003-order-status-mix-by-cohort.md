# CA003 Order Status Mix By Cohort

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/tutorial-join.html
- Source License: PostgreSQL License
- Dialect: ansi
- Tags: cohort-analysis, joins, status-mix

## Problem

Measure the status distribution of orders associated with each customer cohort.

## SQL

```sql
SELECT c.cohort_start,
       o.status,
       COUNT(o.id) AS order_count
FROM first_order_cohorts AS c
LEFT JOIN orders AS o ON o.customer_id = c.customer_id
GROUP BY c.cohort_start, o.status
ORDER BY c.cohort_start ASC, o.status ASC;
```

## Selecto

```elixir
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
```

## Selecto Expr

```elixir
import Kernel, except: [in: 2, not: 1]
import Selecto.Expr

Selecto.configure!(first_order_cohort_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["cohort_start", "orders.status", count("orders.id")])
|> Selecto.group_by(["cohort_start", "orders.status"])
|> Selecto.order_by([asc("cohort_start"), asc("orders.status")])
```

## Selecto Yielded SQL

```sql
select selecto_root.cohort_start, orders.status, COUNT(orders.id)
        from first_order_cohorts selecto_root left join orders orders on orders.customer_id = selecto_root.customer_id
        group by selecto_root.cohort_start, orders.status

        order by selecto_root.cohort_start asc, orders.status asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `first_order_cohorts`
- includes keyword: `left join`
- includes keyword: `status`
- includes keyword: `group by`

## Notes

- Joining the cohort anchor back to events gives a compact retention-quality
  slice without leaving Selecto.
