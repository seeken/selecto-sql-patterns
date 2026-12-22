# F002 Grouped AND/OR Predicates

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-logical.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: filtering, boolean-logic, and, or

## Problem

Find orders in processing/shipped states that are also above a minimum total amount.

## SQL

```sql
SELECT o.order_number, o.status, o.total
FROM orders AS o
WHERE (o.status = 'processing' OR o.status = 'shipped')
  AND o.total > 100
ORDER BY o.total DESC;
```

## Selecto

```elixir
defmodule Patterns.Filtering.F002GroupedAndOrPredicates do
  @moduledoc """
  Processing or shipped orders over 100.
  """

  use Selecto.Repo.Registry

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

  # Selecto.Repo has no builder for OR conditions, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["order_number", "status", "total"])
    |> Selecto.filter([
      {:or, [{"status", "processing"}, {"status", "shipped"}]},
      {"total", {:>, 100}}
    ])
    |> Selecto.order_by({"total", :desc})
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
|> Selecto.select(["order_number", "status", "total"])
|> Selecto.filter(
  compact_and([
    compact_or([eq("status", "processing"), eq("status", "shipped")]),
    gt("total", 100)
  ])
)
|> Selecto.order_by([desc("total")])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, selecto_root.status, selecto_root.total
        from orders selecto_root
        where (((((( selecto_root.status = $1 ) or ( selecto_root.status = $2 ))) and ( selecto_root.total > $3 ))))

        order by selecto_root.total desc
```

**Params:** `["processing", "shipped", 100]`

## Expected SQL Shape

- includes keyword: `where`
- includes keyword: ` and `
- includes keyword: ` or `
- includes keyword: `order by`

## Notes

- Nested boolean logic uses explicit `{:and, [...]}` and `{:or, [...]}` tuples.
- This keeps SQL grouping predictable for non-trivial predicates.
