# S007 In Subquery Plus Root Filter

## Metadata

- Source: SQL Notes for Professionals
- Source URL: http://goalkicker.com/SQLBook/
- Source License: CC BY-SA (Stack Overflow Documentation derivative)
- Dialect: postgres
- Tags: subquery, in, filtering, conjunction

## Problem

Apply a root filter and an `IN` subquery filter in one predicate tree.

## SQL

```sql
SELECT o.order_number, o.customer_id, o.total
FROM orders AS o
WHERE o.status = 'delivered'
  AND o.customer_id IN (
    SELECT c.id
    FROM customers AS c
    WHERE c.tier = 'gold'
  )
ORDER BY o.total DESC;
```

## Selecto

```elixir
gold_customers =
  Selecto.configure!(customer_domain(), connection, adapter: SelectoDBPostgreSQL.Adapter, validate: false)
  |> Selecto.select(["id"])
  |> Selecto.filter({"tier", "gold"})

query =
  Selecto.configure!(order_domain_with_customer_join(), connection, adapter: SelectoDBPostgreSQL.Adapter, validate: false)
  |> Selecto.select(["order_number", "customer_id", "total"])
  |> Selecto.filter({"customer_id", {:subquery, :in, gold_customers}})
  |> Selecto.filter({"status", "delivered"})
  |> Selecto.order_by({"total", :desc})

{sql, params} = Selecto.to_sql(query)
```

## Selecto Expr

```elixir
import Kernel, except: [in: 2, not: 1]
import Selecto.Expr

Selecto.configure!(order_domain_with_customer_join(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["order_number", "customer_id", "total"])
|> Selecto.filter(eq("customer_id", {:subquery, :in, customer_id_subquery_by_tier("gold")}))
|> Selecto.filter(eq("status", "delivered"))
|> Selecto.order_by([desc("total")])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, selecto_root.customer_id, selecto_root.total
        from orders selecto_root
        where (( selecto_root.customer_id in (
        select subq_root_customers.id
        from customers subq_root_customers
        where (( subq_root_customers.tier = $1 ))
      ) ) and ( selecto_root.status = $2 ))

        order by selecto_root.total desc
```

**Params:** `["gold", "delivered"]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `where`
- includes keyword: ` and `
- includes keyword: `in (`

## Notes

- Demonstrates mixed predicate trees with both root and subquery conditions.
- Uses a composed subquery and a root-side filter in the same predicate tree.
- Useful for reproducing common reporting filters from legacy SQL.
