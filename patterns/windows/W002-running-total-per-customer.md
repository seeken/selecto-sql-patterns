# W002 Running Total Per Customer

## Metadata

- Source: Structured Query Language (Wikibooks)
- Source URL: https://en.wikibooks.org/wiki/Structured_Query_Language/Window_functions
- Source License: CC BY-SA 4.0
- Dialect: postgres
- Tags: windows, sum, running-total, partition

## Problem

Calculate a running spend total per customer across ordered rows.

## SQL

```sql
SELECT
  o.id,
  o.customer_id,
  o.total,
  SUM(o.total) OVER (
    PARTITION BY o.customer_id
    ORDER BY o.id
  ) AS running_total
FROM orders AS o;
```

## Selecto

```elixir
defmodule Patterns.Windows.W002RunningTotalPerCustomer do
  @moduledoc """
  The running total of each customer's orders.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :customer_id, :total],
      redact_fields: [],
      columns: %{id: %{type: :integer}, customer_id: %{type: :integer}, total: %{type: :decimal}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for window functions, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["id", "customer_id", "total"])
    |> Selecto.window_function(:sum, ["total"],
      over: [partition_by: ["customer_id"], order_by: [{"id", :asc}]],
      as: "running_total"
    )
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
|> Selecto.select(["id", "customer_id", "total"])
|> Selecto.window_function(:sum, ["total"],
  over: [partition_by: ["customer_id"], order_by: [asc("id")]],
  as: "running_total"
)
```

## Selecto Yielded SQL

```sql
select selecto_root.id, selecto_root.customer_id, selecto_root.total, SUM(selecto_root.total) OVER (PARTITION BY selecto_root.customer_id ORDER BY selecto_root.id ASC) AS running_total
        from orders selecto_root
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `sum`
- includes keyword: `over`
- includes keyword: `order by`

## Notes

- Running totals are row-preserving unlike `GROUP BY` aggregates.
- Uses root fields only, so no additional join resolution is needed.
