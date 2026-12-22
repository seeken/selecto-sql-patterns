# CA001 First Order Cohort Per Customer

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-aggregate.html
- Source License: PostgreSQL License
- Dialect: ansi
- Tags: cohort-analysis, first-event, aggregate

## Problem

Find each customer's first observed order timestamp as the start of their
cohort.

## SQL

```sql
SELECT o.customer_id,
       MIN(o.inserted_at) AS cohort_start
FROM orders AS o
WHERE o.customer_id IS NOT NULL
GROUP BY o.customer_id
ORDER BY o.customer_id ASC;
```

## Selecto

```elixir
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
```

## Selecto Expr

```elixir
import Kernel, except: [in: 2, not: 1]
import Selecto.Expr

Selecto.configure!(order_timeseries_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["customer_id", as(min("inserted_at"), "cohort_start")])
|> Selecto.filter(not_null("customer_id"))
|> Selecto.group_by(["customer_id"])
|> Selecto.order_by([asc("customer_id")])
```

## Selecto Yielded SQL

```sql
select selecto_root.customer_id, MIN(selecto_root.inserted_at)
        from orders selecto_root
        where (( selecto_root.customer_id is not null ))

        group by selecto_root.customer_id

        order by selecto_root.customer_id asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `min`
- includes keyword: `customer_id`
- includes keyword: `group by`
- includes keyword: `order by`

## Notes

- This pattern produces the first-event cohort anchor used by later examples.
