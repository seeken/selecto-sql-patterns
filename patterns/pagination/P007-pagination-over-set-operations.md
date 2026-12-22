# P007 Pagination Over Set Operations

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/queries-union.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: pagination, set-operations, union-all

## Problem

Paginate a combined active+archived feed after unioning both sources.

## SQL

```sql
(
  SELECT o.order_number, o.total
  FROM orders AS o
)
UNION ALL
(
  SELECT ao.order_number, ao.total
  FROM archived_orders AS ao
)
ORDER BY order_number ASC
LIMIT 20 OFFSET 20;
```

## Selecto

```elixir
defmodule Patterns.Pagination.P007PaginationOverSetOperations do
  @moduledoc """
  The second page of 20 rows over current and archived orders together.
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

    orders
    |> Selecto.union(archived_orders, all: true)
    |> Selecto.order_by({"order_number", :asc})
    |> Selecto.limit(20)
    |> Selecto.offset(20)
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
|> Selecto.order_by(asc("order_number"))
|> Selecto.limit(20)
|> Selecto.offset(20)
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
ORDER BY 1 asc
limit 20
offset 20
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `union all`
- includes keyword: `order by`
- includes keyword: `limit`
- includes keyword: `offset`

## Notes

- Pagination now applies on the merged set result (outer `ORDER BY/LIMIT/OFFSET`).
- Useful for timeline views spanning active and archived storage.
