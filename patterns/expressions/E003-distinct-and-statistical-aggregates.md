# E003 Distinct And Statistical Aggregates

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-aggregate.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: expressions, aggregates, count-distinct, statistics

## Problem

Report each order status with distinct customer coverage and basic dispersion
metrics for totals.

## SQL

```sql
SELECT o.status,
       COUNT(DISTINCT o.customer_id) AS distinct_customer_count,
       STDDEV(o.total) AS stddev_total,
       VARIANCE(o.total) AS variance_total
FROM orders AS o
GROUP BY o.status
ORDER BY o.status ASC;
```

## Selecto

```elixir
defmodule Patterns.Expressions.E003DistinctAndStatisticalAggregates do
  @moduledoc """
  Distinct customers and the spread of order totals in each status.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :customer_id, :status, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        customer_id: %{type: :integer},
        status: %{type: :string},
        total: %{type: :decimal}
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
    |> Selecto.select([
      "status",
      Expr.as(Expr.count_distinct("customer_id"), "distinct_customer_count"),
      Expr.as(Expr.stddev("total"), "stddev_total"),
      Expr.as(Expr.variance("total"), "variance_total")
    ])
    |> Selecto.group_by(["status"])
    |> Selecto.order_by({"status", :asc})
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

Selecto.configure!(order_domain_with_customer_join(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select([
  "status",
  as(count_distinct("customer_id"), "distinct_customer_count"),
  as(stddev("total"), "stddev_total"),
  as(variance("total"), "variance_total")
])
|> Selecto.group_by(["status"])
|> Selecto.order_by([asc("status")])
```

## Selecto Yielded SQL

```sql
select selecto_root.status, COUNT(DISTINCT selecto_root.customer_id), stddev(selecto_root.total), variance(selecto_root.total)
        from orders selecto_root
        group by selecto_root.status

        order by selecto_root.status asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `count(distinct`
- includes keyword: `stddev`
- includes keyword: `variance`
- includes keyword: `group by`

## Notes

- MSSQL uses adapter-specific names for standard deviation and variance.
- SQLite live smoke validation leaves this generated-only unless aggregate
  functions are registered in the connection.
