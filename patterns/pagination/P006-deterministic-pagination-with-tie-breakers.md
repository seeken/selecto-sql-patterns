# P006 Deterministic Pagination With Tie-Breakers

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/queries-order.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: pagination, deterministic, tie-breaker

## Problem

Paginate rows by a primary sort key with a deterministic secondary tie-breaker.

## SQL

```sql
SELECT o.id, o.order_number, o.total
FROM orders AS o
ORDER BY o.total DESC, o.id DESC
LIMIT 20 OFFSET 40;
```

## Selecto

```elixir
defmodule Patterns.Pagination.P006DeterministicPaginationWithTieBreakers do
  @moduledoc """
  The third page of 20 orders by total, with the id to settle ties.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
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

  # Selecto.Repo has no builder for NULL ordering, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["id", "order_number", "total"])
    |> Selecto.order_by([Expr.desc_nulls_first("total"), {"id", :desc}])
    |> Selecto.limit(20)
    |> Selecto.offset(40)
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
|> Selecto.select(["id", "order_number", "total"])
|> Selecto.order_by([desc("total")])
|> Selecto.order_by([desc("id")])
|> Selecto.limit(20)
|> Selecto.offset(40)
```

## Selecto Yielded SQL

```sql
select selecto_root.id, selecto_root.order_number, selecto_root.total
        from orders selecto_root
        order by selecto_root.total desc, selecto_root.id desc

        limit 20
        offset 40
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `order by`
- includes keyword: `desc`
- includes keyword: `limit`
- includes keyword: `offset`

## Notes

- Add a stable secondary key to avoid page jitter on ties.
- This pattern is essential for repeatable exports and infinite scroll.
