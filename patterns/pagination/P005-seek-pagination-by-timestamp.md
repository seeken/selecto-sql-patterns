# P005 Seek Pagination By Timestamp

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/queries-limit.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: pagination, keyset, timestamp, seek

## Problem

Fetch the next page using a timestamp seek anchor with deterministic tie-breaking.

## SQL

```sql
SELECT o.id, o.order_number, o.inserted_at, o.total
FROM orders AS o
WHERE o.inserted_at > TIMESTAMP '2024-01-15 00:00:00'
ORDER BY o.inserted_at ASC, o.id ASC
LIMIT 25;
```

## Selecto

```elixir
defmodule Patterns.Pagination.P005SeekPaginationByTimestamp do
  @moduledoc """
  The 25 orders after a given time.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo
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

  def query(session, after_time) do
    session
    |> Repo.from(:orders)
    |> Repo.select(["id", "order_number", "inserted_at", "total"])
    |> Repo.where({"inserted_at", {:>, after_time}})
    |> Repo.order_by(["inserted_at", "id"])
    |> Repo.limit(25)
  end

  def run(adapter, connection, after_time) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query(after_time)
    |> Repo.rows()
  end
end
```

## Selecto Expr

```elixir
import Kernel, except: [in: 2, not: 1]
import Selecto.Expr

Selecto.configure!(order_timeseries_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["id", "order_number", "inserted_at", "total"])
|> Selecto.filter(gt("inserted_at", ~N[2024-01-15 00:00:00]))
|> Selecto.order_by([asc("inserted_at")])
|> Selecto.order_by([asc("id")])
|> Selecto.limit(25)
```

## Selecto Yielded SQL

```sql
select selecto_root.id, selecto_root.order_number, selecto_root.inserted_at, selecto_root.total
        from orders selecto_root
        where (( selecto_root.inserted_at > $1 ))

        order by selecto_root.inserted_at asc, selecto_root.id asc

        limit 25
```

**Params:** `[~N[2024-01-15 00:00:00]]`

## Expected SQL Shape

- includes keyword: `inserted_at`
- includes keyword: `>`
- includes keyword: `order by`
- includes keyword: `limit`

## Notes

- Timestamp keyset pagination scales better than large offset scans.
- Add a stable secondary key (`id`) to avoid duplicate/missing rows on equal timestamps.
