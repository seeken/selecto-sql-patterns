# SO002 Union All Current And Archived Orders

## Metadata

- Source: PostgreSQL Tutorial
- Source URL: https://www.postgresql.org/docs/current/tutorial-sql.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: set-operations, union-all, archival

## Problem

Combine current and archived order rows while preserving duplicates.

## SQL

```sql
SELECT o.order_number, o.total
FROM orders AS o
UNION ALL
SELECT ao.order_number, ao.total
FROM archived_orders AS ao;
```

## Selecto

```elixir
defmodule Patterns.SetOperations.So002UnionAllCurrentAndArchivedOrders do
  @moduledoc """
  Current and archived orders in one list, duplicates kept.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :total],
      redact_fields: [],
      columns: %{id: %{type: :integer}, order_number: %{type: :string}, total: %{type: :decimal}},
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
      fields: [:id, :order_number, :total],
      redact_fields: [],
      columns: %{id: %{type: :integer}, order_number: %{type: :string}, total: %{type: :decimal}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for set operations, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)
    {:ok, archived_orders} = Session.engine(session, :archived_orders)

    orders = Selecto.select(orders, ["order_number", "total"])
    archived_orders = Selecto.select(archived_orders, ["order_number", "total"])

    Selecto.union(orders, archived_orders, all: true)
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

current_orders =
  Selecto.configure!(order_domain(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(["order_number", "total"])

archived_orders =
  Selecto.configure!(archived_order_domain(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(["order_number", "total"])

Selecto.union(current_orders, archived_orders, all: true)
```

## Selecto Yielded SQL

```sql
(
        select selecto_root.order_number, selecto_root.total
        from orders selecto_root)
UNION ALL
(
        select selecto_root.order_number, selecto_root.total
        from archived_orders selecto_root)
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `union all`
- includes keyword: `from orders`
- includes keyword: `from archived_orders`

## Notes

- `all: true` maps to `UNION ALL` and avoids duplicate-elimination overhead.
- This shape is useful for time-partitioned archival tables.
