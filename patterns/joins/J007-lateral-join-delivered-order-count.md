# J007 Lateral Join Delivered Order Count

## Metadata

- Source: PostgreSQL Tutorial
- Source URL: https://www.postgresql.org/docs/current/tutorial-sql.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: joins, lateral-join, subquery, correlated, escape-hatch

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
subquery_query =
  Selecto.configure!(order_domain(), connection, adapter: SelectoDBPostgreSQL.Adapter, validate: false)
  |> Selecto.select([{:count, "*"}])
  |> Selecto.filter({"status", "delivered"})

query =
  Selecto.configure!(product_domain(), connection, adapter: SelectoDBPostgreSQL.Adapter, validate: false)
  |> Selecto.select([
    "name",
    {:field, {:raw_sql, "delivered_stats.count"}, "delivered_order_count"}
  ])
  |> Selecto.lateral_join(:left, fn _ -> subquery_query end, "delivered_stats")

{sql, params} = Selecto.to_sql(query)
```

## Selecto Expr

```elixir
import Kernel, except: [in: 2, not: 1]
import Selecto.Expr

subquery_query =
  Selecto.configure!(order_domain(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(count: "*")
  |> Selecto.filter(eq("status", "delivered"))

Selecto.configure!(product_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["name", as({:raw_sql, "delivered_stats.count"}, "delivered_order_count")])
|> Selecto.lateral_join(:left, fn _ -> subquery_query end, "delivered_stats")
```

## Selecto Yielded SQL

```sql
select selecto_root."name", delivered_stats.count
        from products selecto_root LEFT JOIN LATERAL (
        select count(*)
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
- Current Selecto lateral projection still needs a raw selector tuple for aliased columns.
- Keeps subquery parameters in global placeholder order.
