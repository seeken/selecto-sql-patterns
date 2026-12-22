# P003 Descending Keyset Window

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/queries-limit.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: pagination, keyset, descending

## Problem

Page backward from a known `id` anchor using descending keyset semantics.

## SQL

```sql
SELECT o.id, o.order_number, o.total
FROM orders AS o
WHERE o.id < 5000
ORDER BY o.id DESC
LIMIT 20;
```

## Selecto

```elixir
defmodule Patterns.Pagination.P003DescendingKeysetWindow do
  @moduledoc """
  The 20 orders before a given id, newest first.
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

  def query(session, before_id) do
    session
    |> Repo.from(:orders)
    |> Repo.select(["id", "order_number", "total"])
    |> Repo.where({"id", {:<, before_id}})
    |> Repo.order_by("id", :desc)
    |> Repo.limit(20)
  end

  def run(adapter, connection, before_id) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query(before_id)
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
|> Selecto.filter(lt("id", 5000))
|> Selecto.order_by([desc("id")])
|> Selecto.limit(20)
```

## Selecto Yielded SQL

```sql
select selecto_root.id, selecto_root.order_number, selecto_root.total
        from orders selecto_root
        where (( selecto_root.id < $1 ))

        order by selecto_root.id desc

        limit 20
```

**Params:** `[5000]`

## Expected SQL Shape

- includes keyword: `where`
- includes keyword: `<`
- includes keyword: `order by`
- includes keyword: `limit`

## Notes

- For descending keyset paging, use `< anchor` plus `ORDER BY ... DESC`.
- This avoids offset drift on mutable datasets.
