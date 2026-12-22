# Q007 Shape With CTE Handoff

## Metadata

- Source: Selecto Query Members Tests
- Source URL: https://github.com/seeken/selecto
- Source License: MIT
- Dialect: postgres
- Tags: shaping, cte, query-members

## Problem

Use a named CTE member as a handoff stage for shaping final projections.

## SQL

```sql
WITH delivered_totals (id, total) AS (
  SELECT o.id, o.total
  FROM orders AS o
  WHERE o.status = 'delivered'
)
SELECT o.order_number, c.name, dt.total
FROM orders AS o
LEFT JOIN customers AS c ON c.id = o.customer_id
LEFT JOIN delivered_totals AS dt ON dt.id = o.id
ORDER BY o.order_number ASC;
```

## Selecto

```elixir
defmodule Patterns.QueryShaping.Q007ShapeWithCteHandoff do
  @moduledoc """
  A named CTE and an association in one projection.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :customer_id, :status, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        customer_id: %{type: :integer},
        status: %{type: :string},
        total: %{type: :decimal}
      },
      associations: %{
        customer: %{
          queryable: :customers,
          field: :customer,
          owner_key: :customer_id,
          related_key: :id
        }
      }
    },
    schemas: %{
      customers: %{
        source_table: "customers",
        primary_key: :id,
        fields: [:id, :name],
        redact_fields: [],
        columns: %{id: %{type: :integer}, name: %{type: :string}},
        associations: %{}
      },
      delivered_orders: %{
        source_table: "orders",
        primary_key: :id,
        fields: [:id, :status, :total],
        redact_fields: [],
        columns: %{id: %{type: :integer}, status: %{type: :string}, total: %{type: :decimal}},
        associations: %{}
      }
    },
    joins: %{customer: %{type: :left, name: "customer"}},
    query_members: %{
      ctes: %{
        delivered_totals: %{
          source: :delivered_orders,
          query: %{select: ["id", "total"], filter: ["eq", "status", "delivered"]},
          join: %{owner_key: :id, related_key: :id, type: :left}
        }
      }
    }
  }

  # Selecto.Repo has no builder for query members, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.with_cte(:delivered_totals)
    |> Selecto.select(["order_number", "customer.name", "delivered_totals.total"])
    |> Selecto.order_by({"order_number", :asc})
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

Selecto.configure!(order_domain_with_shape_members(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.with_cte(:delivered_totals)
|> Selecto.select(["order_number", "customer.name", "delivered_totals.total"])
|> Selecto.order_by([asc("order_number")])
```

## Selecto Yielded SQL

```sql
WITH delivered_totals (id, total) AS (

        select cte_delivered_totals.id, cte_delivered_totals.total
        from orders cte_delivered_totals
        where (( cte_delivered_totals.status = $1 ))

)

        select selecto_root.order_number, customer."name", delivered_totals.total
        from orders selecto_root left join customers customer on customer.id = selecto_root.customer_id left join delivered_totals delivered_totals on delivered_totals.id = selecto_root.id
        order by selecto_root.order_number asc
```

**Params:** `["delivered"]`

## Expected SQL Shape

- includes keyword: `with`
- includes keyword: `delivered_totals`
- includes keyword: `left join`
- includes keyword: `order by`

## Notes

- CTE handoff shapes help split expensive logic from final display selection.
- Query-member CTEs keep reusable staging definitions centralized.
