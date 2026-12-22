# F005 NOT Predicate Wrapping

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-logical.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: filtering, not, boolean-logic

## Problem

Exclude cancelled orders while keeping a minimum total threshold.

## SQL

```sql
SELECT o.order_number, o.status, o.total
FROM orders AS o
WHERE NOT (o.status = 'cancelled')
  AND o.total > 50
ORDER BY o.total DESC;
```

## Selecto

```elixir
defmodule Patterns.Filtering.F005NotPredicateWrapping do
  @moduledoc """
  Orders over 50 that were not cancelled.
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

  # Selecto.Repo has no builder for NOT conditions, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["order_number", "status", "total"])
    |> Selecto.filter([{:not, {"status", "cancelled"}}, {"total", {:>, 50}}])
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
|> Selecto.filter(not eq("status", "cancelled"))
|> Selecto.filter(gt("total", 50))
|> Selecto.order_by([desc("total")])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, selecto_root.status, selecto_root.total
        from orders selecto_root
        where ((not (  selecto_root.status = $1  ) ) and ( selecto_root.total > $2 ))

        order by selecto_root.total desc
```

**Params:** `["cancelled", 50]`

## Expected SQL Shape

- includes keyword: `not (`
- includes keyword: `where`
- includes keyword: `>`
- includes keyword: `order by`

## Notes

- Wrap individual predicates with `{:not, predicate}` for explicit negation.
- Keep additional filters separate to preserve readability.
