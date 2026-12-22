# J007 Lateral Join Delivered Order Count

## Metadata

- Source: PostgreSQL Tutorial
- Source URL: https://www.postgresql.org/docs/current/tutorial-sql.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: joins, lateral-join, subquery, correlated

## Problem

Attach a per-row lateral subquery result (delivered order count) beside each product.

## SQL

```sql
SELECT p.name, s.delivered_order_count
FROM products AS p
LEFT JOIN LATERAL (
  SELECT COUNT(*) AS delivered_order_count
  FROM orders AS o
  WHERE o.status = 'delivered'
) AS s ON TRUE;
```

## Selecto

```elixir
defmodule Patterns.Joins.J007LateralJoinDeliveredOrderCount do
  @moduledoc """
  Every product beside the number of delivered orders.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo.Session

  domain :products, %{
    name: "Products",
    source: %{
      source_table: "products",
      primary_key: :id,
      fields: [:id, :name],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :status],
      redact_fields: [],
      columns: %{id: %{type: :integer}, status: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for lateral joins, so this uses the session's engine.
  def query(session) do
    {:ok, products} = Session.engine(session, :products)
    {:ok, orders} = Session.engine(session, :orders)

    delivered =
      orders
      |> Selecto.select([Expr.as(Expr.count("*"), "delivered_order_count")])
      |> Selecto.filter({"status", "delivered"})

    products
    |> Selecto.lateral_join(:left, fn _products -> delivered end, "delivered",
      preserve_projection_aliases: true
    )
    |> Selecto.select([
      "name",
      Expr.as(
        Expr.lateral_field("delivered", "delivered_order_count"),
        "delivered_order_count"
      )
    ])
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

delivered_orders =
  Selecto.configure!(order_domain(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select([as(count("*"), "delivered_order_count")])
  |> Selecto.filter(eq("status", "delivered"))

Selecto.configure!(product_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.lateral_join(:left, fn _ -> delivered_orders end, "delivered_stats",
  preserve_projection_aliases: true
)
|> Selecto.select([
  "name",
  as(
    lateral_field("delivered_stats", "delivered_order_count"),
    "delivered_order_count"
  )
])
```

## Selecto Yielded SQL

```sql
select selecto_root."name", delivered_stats.delivered_order_count
        from products selecto_root LEFT JOIN LATERAL (
        select count(*) AS delivered_order_count
        from orders subq_root_orders
        where (( subq_root_orders.status = $1 ))
      ) AS delivered_stats ON true
```

**Params:** `["delivered"]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `left join lateral`
- includes keyword: `count`
- includes keyword: `where`

## Notes

- Uses `LATERAL` for subqueries that can be attached as join-time projections.
- `preserve_projection_aliases: true` names the lateral columns, and `lateral_field/2` selects one; add the join before the select.
- Keeps subquery parameters in global placeholder order.
