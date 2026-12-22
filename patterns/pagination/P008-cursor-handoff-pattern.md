# P008 Cursor Handoff Pattern

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/queries-order.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: pagination, cursor, keyset

## Problem

Resume pagination using a cursor composed of a primary and tie-breaker key.

## SQL

```sql
SELECT o.id, o.order_number, o.total
FROM orders AS o
WHERE o.total < 1000
   OR (o.total = 1000 AND o.id < 500)
ORDER BY o.total DESC, o.id DESC
LIMIT 20;
```

## Selecto

```elixir
defmodule Patterns.Pagination.P008CursorHandoffPattern do
  @moduledoc """
  The 20 orders after a cursor made of a total and an id.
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

  # Selecto.Repo has no builder for OR conditions, so this uses the session's engine.
  def query(session, {total, id}) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["id", "order_number", "total"])
    |> Selecto.filter(
      {:or,
       [
         {"total", {:<, total}},
         {:and, [{"total", total}, {"id", {:<, id}}]}
       ]}
    )
    |> Selecto.order_by([{"total", :desc}, {"id", :desc}])
    |> Selecto.limit(20)
  end

  def run(adapter, connection, cursor) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query(cursor)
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
|> Selecto.select(["id", "order_number", "total"])
|> Selecto.filter(
  compact_or([lt("total", 1000), compact_and([eq("total", 1000), lt("id", 500)])])
)
|> Selecto.order_by([desc("total")])
|> Selecto.order_by([desc("id")])
|> Selecto.limit(20)
```

## Selecto Yielded SQL

```sql
select selecto_root.id, selecto_root.order_number, selecto_root.total
        from orders selecto_root
        where (((( selecto_root.total < $1 ) or ((( selecto_root.total = $2 ) and ( selecto_root.id < $3 ))))))

        order by selecto_root.total desc, selecto_root.id desc

        limit 20
```

**Params:** `[1000, 1000, 500]`

## Expected SQL Shape

- includes keyword: `where`
- includes keyword: ` or `
- includes keyword: `order by`
- includes keyword: `limit`

## Notes

- Composite cursor predicates preserve deterministic traversal across pages.
- Use this for high-volume feeds where offset pagination is too expensive.
