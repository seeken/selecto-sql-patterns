# P002 Keyset Pagination By ID

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/queries-limit.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: pagination, keyset, seek, id

## Problem

Fetch the next page after a known `id` anchor using keyset pagination.

## SQL

```sql
SELECT o.id, o.order_number, o.total
FROM orders AS o
WHERE o.id > 1000
ORDER BY o.id ASC
LIMIT 25;
```

## Selecto

```elixir
defmodule Patterns.Pagination.P002KeysetPaginationById do
  @moduledoc """
  The 25 orders after a given id.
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

  def query(session, after_id) do
    session
    |> Repo.from(:orders)
    |> Repo.select(["id", "order_number", "total"])
    |> Repo.where({"id", {:>, after_id}})
    |> Repo.order_by("id")
    |> Repo.limit(25)
  end

  def run(adapter, connection, after_id) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query(after_id)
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
|> Selecto.filter(gt("id", 1000))
|> Selecto.order_by([asc("id")])
|> Selecto.limit(25)
```

## Selecto Yielded SQL

```sql
select selecto_root.id, selecto_root.order_number, selecto_root.total
        from orders selecto_root
        where (( selecto_root.id > $1 ))

        order by selecto_root.id asc

        limit 25
```

**Params:** `[1000]`

## Expected SQL Shape

- includes keyword: `where`
- includes keyword: `>`
- includes keyword: `order by`
- includes keyword: `limit`

## Notes

- Keyset pagination scales better than large offsets.
- The anchor predicate must match the ordering column(s).
