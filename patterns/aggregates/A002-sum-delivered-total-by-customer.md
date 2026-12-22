# A002 Sum Delivered Total By Customer

## Metadata

- Source: PostgreSQL Tutorial
- Source URL: https://www.postgresql.org/docs/current/tutorial-sql.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: aggregates, sum, group-by, filtering

## Problem

Compute delivered revenue per customer.

## SQL

```sql
SELECT o.customer_id, SUM(o.total) AS total_spend
FROM orders AS o
WHERE o.status = 'delivered'
GROUP BY o.customer_id
ORDER BY o.customer_id ASC;
```

## Selecto

```elixir
defmodule Patterns.Aggregates.A002SumDeliveredTotalByCustomer do
  @moduledoc """
  Delivered revenue of each customer.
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
    |> Selecto.select(["customer_id", Expr.as(Expr.sum("total"), "total_spend")])
    |> Selecto.filter({"status", "delivered"})
    |> Selecto.group_by(["customer_id"])
    |> Selecto.order_by(Expr.asc_nulls_last("customer_id"))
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
|> Selecto.select(["customer_id", as(sum("total"), "total_spend")])
|> Selecto.filter(eq("status", "delivered"))
|> Selecto.group_by(["customer_id"])
|> Selecto.order_by([asc("customer_id")])
```

## Selecto Yielded SQL

```sql
select selecto_root.customer_id, SUM(selecto_root.total)
        from orders selecto_root
        where (( selecto_root.status = $1 ))

        group by selecto_root.customer_id

        order by selecto_root.customer_id asc
```

**Params:** `["delivered"]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `sum`
- includes keyword: `where`
- includes keyword: `group by`

## Notes

- Keeps the aggregate alias (`total_spend`) for downstream joins or CTE reuse.
- Uses the joined-order domain so `customer_id` exists on the root schema.
