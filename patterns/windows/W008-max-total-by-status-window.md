# W008 Max Total By Status Window

## Metadata

- Source: Structured Query Language (Wikibooks)
- Source URL: https://en.wikibooks.org/wiki/Structured_Query_Language/Window_functions
- Source License: CC BY-SA 4.0
- Dialect: postgres
- Tags: windows, max, partition

## Problem

Annotate each order row with the maximum order total in its status partition.

## SQL

```sql
SELECT
  o.order_number,
  o.status,
  o.total,
  MAX(o.total) OVER (PARTITION BY o.status) AS status_max_total
FROM orders AS o;
```

## Selecto

```elixir
defmodule Patterns.Windows.W008MaxTotalByStatusWindow do
  @moduledoc """
  Each order beside the largest total in its status.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :status, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        status: %{type: :string},
        total: %{type: :decimal}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for window functions, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["order_number", "status", "total"])
    |> Selecto.window_function(:max, ["total"],
      over: [partition_by: ["status"]],
      as: "status_max_total"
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

Selecto.configure!(order_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["order_number", "status", "total"])
|> Selecto.window_function(:max, ["total"],
  over: [partition_by: ["status"]],
  as: "status_max_total"
)
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, selecto_root.status, selecto_root.total, MAX(selecto_root.total) OVER (PARTITION BY selecto_root.status) AS status_max_total
        from orders selecto_root
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `max`
- includes keyword: `over`
- includes keyword: `partition by`

## Notes

- Row-preserving partition maxima are useful for top-gap calculations.
- Avoids separate aggregate subqueries when full row context is needed.
