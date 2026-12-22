# S008 Compare Total Against ALL Subquery

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/functions-subquery.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: subquery, all, comparison

## Problem

Find orders whose total is greater than every total in a comparison subset.

## SQL

```sql
SELECT o.order_number, o.status, o.total
FROM orders AS o
WHERE o.total > ALL (
  SELECT i.total
  FROM orders AS i
  WHERE i.status = 'returned'
)
ORDER BY o.total DESC;
```

## Selecto

```elixir
defmodule Patterns.Subqueries.S008CompareTotalAgainstAllSubquery do
  @moduledoc """
  Orders larger than every returned order.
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

    returned_totals =
      orders
      |> Selecto.select(["total"])
      |> Selecto.filter({"status", "returned"})

    session
    |> Repo.from(:orders)
    |> Repo.select(["order_number", "status", "total"])
    |> Repo.where({"total", :>, {:subquery, :all, returned_totals}})
    |> Repo.order_by("total", :desc)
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
|> Selecto.filter({"total", :>, {:subquery, :all, order_total_subquery_by_status("returned")}})
|> Selecto.order_by([desc("total")])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, selecto_root.status, selecto_root.total
        from orders selecto_root
        where (( selecto_root.total > all (
        select subq_root_orders.total
        from orders subq_root_orders
        where (( subq_root_orders.status = $1 ))
      ) ))

        order by selecto_root.total desc
```

**Params:** `["returned"]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: ` all (`
- includes keyword: `where`
- includes keyword: `order by`

## Notes

- `ALL` compares against every row produced by the subquery.
- The comparison set is built with Selecto, not embedded SQL text.
- This pattern is useful for outlier detection and threshold checks.
