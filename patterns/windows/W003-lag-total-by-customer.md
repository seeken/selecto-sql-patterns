# W003 Lag Total By Customer

## Metadata

- Source: Structured Query Language (Wikibooks)
- Source URL: https://en.wikibooks.org/wiki/Structured_Query_Language/Window_functions
- Source License: CC BY-SA 4.0
- Dialect: postgres
- Tags: windows, lag, partition, ordering

## Problem

Return each order with the previous order total for the same customer.

## SQL

```sql
SELECT
  o.id,
  o.customer_id,
  o.total,
  LAG(o.total, 1) OVER (
    PARTITION BY o.customer_id
    ORDER BY o.id
  ) AS prev_total
FROM orders AS o;
```

## Selecto

```elixir
defmodule Patterns.Windows.W003LagTotalByCustomer do
  @moduledoc """
  Each order with the total of the same customer's previous order.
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
    |> Selecto.window_function(:lag, ["total", 1],
      over: [partition_by: ["customer_id"], order_by: [{"id", :asc}]],
      as: "prev_total"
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
|> Selecto.window_function(:lag, ["total", 1],
  over: [partition_by: ["customer_id"], order_by: [asc("id")]],
  as: "prev_total"
)
```

## Selecto Yielded SQL

```sql
select selecto_root.id, selecto_root.customer_id, selecto_root.total, LAG(selecto_root.total) OVER (PARTITION BY selecto_root.customer_id ORDER BY selecto_root.id ASC) AS prev_total
        from orders selecto_root
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `lag`
- includes keyword: `over`
- includes keyword: `partition by`

## Notes

- Useful for change-detection logic and deltas between sequential events.
- Keeps row-level detail while adding comparative context.
