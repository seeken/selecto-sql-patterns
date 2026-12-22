# P001 Offset/Limit With Stable Order

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/queries-limit.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: pagination, limit, offset, ordering

## Problem

Fetch page 3 of an order list using deterministic row ordering.

## SQL

```sql
SELECT o.id, o.order_number, o.total
FROM orders AS o
ORDER BY o.id ASC
LIMIT 25 OFFSET 50;
```

## Selecto

```elixir
defmodule Patterns.Pagination.P001OffsetLimitWithStableOrder do
  @moduledoc """
  The third page of 25 orders.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo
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

  def query(session) do
    session
    |> Repo.from(:orders)
    |> Repo.select(["id", "order_number", "total"])
    |> Repo.order_by("id")
    |> Repo.limit(25)
    |> Repo.offset(50)
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Repo.rows()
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
|> Selecto.select(["id", "order_number", "total"])
|> Selecto.order_by(asc("id"))
|> Selecto.limit(25)
|> Selecto.offset(50)
```

## Selecto Yielded SQL

```sql
select selecto_root.id, selecto_root.order_number, selecto_root.total
        from orders selecto_root
        order by selecto_root.id asc

        limit 25
        offset 50
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `order by`
- includes keyword: `limit`
- includes keyword: `offset`
- includes keyword: `from orders`

## Notes

- Always pair `LIMIT/OFFSET` with a stable `ORDER BY`.
- Offset pagination is simple but can degrade on large offsets.
