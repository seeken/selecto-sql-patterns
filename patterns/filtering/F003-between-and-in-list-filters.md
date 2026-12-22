# F003 Between And IN-List Filters

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-comparisons.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: filtering, between, in-list, ranges

## Problem

Filter orders to a target total range and a constrained set of statuses.

## SQL

```sql
SELECT o.order_number, o.status, o.total
FROM orders AS o
WHERE o.total BETWEEN 100 AND 500
  AND o.status IN ('processing', 'shipped', 'delivered')
ORDER BY o.order_number ASC;
```

## Selecto

```elixir
defmodule Patterns.Filtering.F003BetweenAndInListFilters do
  @moduledoc """
  Orders in a range of totals and a list of statuses.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo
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

  def query(session) do
    session
    |> Repo.from(:orders)
    |> Repo.select(["order_number", "status", "total"])
    |> Repo.where([
      {"total", {:between, 100, 500}},
      {"status", ["processing", "shipped", "delivered"]}
    ])
    |> Repo.order_by("order_number")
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
|> Selecto.select(["order_number", "status", "total"])
|> Selecto.filter(between("total", 100, 500))
|> Selecto.filter("status" in ["processing", "shipped", "delivered"])
|> Selecto.order_by([asc("order_number")])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, selecto_root.status, selecto_root.total
        from orders selecto_root
        where (( selecto_root.total between $1 and $2 ) and ( selecto_root.status = ANY($3) ))

        order by selecto_root.order_number asc
```

**Params:** `[100, 500, ["processing", "shipped", "delivered"]]`

## Expected SQL Shape

- includes keyword: `between`
- includes keyword: `any(`
- includes keyword: `where`
- includes keyword: `order by`

## Notes

- `{:between, min, max}` emits a SQL `BETWEEN` clause for numeric fields.
- For Postgres, `{:in, list}` compiles to `= ANY($n)`.
