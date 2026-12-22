# T008 Timestamp-Based Set Merge

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/queries-union.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: time-series, set-operations, merge

## Problem

Merge current and archived event streams into one timestamp-ordered feed.

## SQL

```sql
(SELECT o.order_number, o.inserted_at, o.total
 FROM orders AS o)
UNION ALL
(SELECT ao.order_number, ao.inserted_at, ao.total
 FROM archived_orders AS ao)
ORDER BY inserted_at DESC
LIMIT 50;
```

## Selecto

```elixir
defmodule Patterns.TimeSeries.T008TimestampBasedSetMerge do
  @moduledoc """
  The 50 newest rows over current and archived orders together.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :inserted_at, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        inserted_at: %{type: :naive_datetime},
        total: %{type: :decimal}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  domain :archived_orders, %{
    name: "Archived orders",
    source: %{
      source_table: "archived_orders",
      primary_key: :id,
      fields: [:id, :order_number, :inserted_at, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        inserted_at: %{type: :naive_datetime},
        total: %{type: :decimal}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for set operations, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)
    {:ok, archived_orders} = Session.engine(session, :archived_orders)

    orders = Selecto.select(orders, ["order_number", "inserted_at", "total"])
    archived_orders = Selecto.select(archived_orders, ["order_number", "inserted_at", "total"])

    orders
    |> Selecto.union(archived_orders, all: true)
    |> Selecto.order_by({"inserted_at", :desc})
    |> Selecto.limit(50)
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

current_events =
  Selecto.configure!(order_timeseries_domain(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(["order_number", "inserted_at", "total"])

archived_events =
  Selecto.configure!(archived_order_timeseries_domain(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(["order_number", "inserted_at", "total"])

Selecto.union(current_events, archived_events, all: true)
|> Selecto.order_by([desc("inserted_at")])
|> Selecto.limit(50)
```

## Selecto Yielded SQL

```sql
(
        select selecto_root.order_number, selecto_root.inserted_at, selecto_root.total
        from orders selecto_root)
UNION ALL
(
        select selecto_root.order_number, selecto_root.inserted_at, selecto_root.total
        from archived_orders selecto_root)
ORDER BY 2 desc
limit 50
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `union all`
- includes keyword: `inserted_at`
- includes keyword: `order by`
- includes keyword: `limit`

## Notes

- Time-ordered set merges are common for cold/hot storage read paths.
- Apply ordering and limits on the outer merged result.
