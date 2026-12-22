# S009 Compare Total Against ANY Subquery

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-subquery.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: subquery, any, comparison

## Problem

Find orders whose total is below at least one reference total from delivered orders.

## SQL

```sql
SELECT o.order_number, o.status, o.total
FROM orders AS o
WHERE o.total < ANY (
  SELECT i.total
  FROM orders AS i
  WHERE i.status = 'delivered'
)
ORDER BY o.total ASC;
```

## Selecto

```elixir
defmodule Patterns.Subqueries.S009CompareTotalAgainstAnySubquery do
  @moduledoc """
  Orders smaller than at least one delivered order.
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
    {:ok, orders} = Session.engine(session, :orders)

    delivered_totals =
      orders
      |> Selecto.select(["total"])
      |> Selecto.filter({"status", "delivered"})

    session
    |> Repo.from(:orders)
    |> Repo.select(["order_number", "status", "total"])
    |> Repo.where({"total", :<, {:subquery, :any, delivered_totals}})
    |> Repo.order_by("total", :asc)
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
|> Selecto.filter({"total", :<, {:subquery, :any, order_total_subquery_by_status("delivered")}})
|> Selecto.order_by([asc("total")])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, selecto_root.status, selecto_root.total
        from orders selecto_root
        where (( selecto_root.total < any (
        select subq_root_orders.total
        from orders subq_root_orders
        where (( subq_root_orders.status = $1 ))
      ) ))

        order by selecto_root.total asc
```

**Params:** `["delivered"]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: ` any (`
- includes keyword: `where`
- includes keyword: `order by`

## Notes

- `ANY` compares against at least one row from the subquery.
- The reference totals come from a composed Selecto subquery.
- Useful for relative comparisons without hardcoded thresholds.
