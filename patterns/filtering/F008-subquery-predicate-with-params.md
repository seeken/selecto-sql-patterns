# F008 Subquery Predicate With Params

## Metadata

- Source: SQL Notes for Professionals
- Source URL: http://goalkicker.com/SQLBook/
- Source License: CC BY-SA (Stack Overflow Documentation derivative)
- Dialect: postgres
- Tags: filtering, subquery, params

## Problem

Apply a parameterized `IN` subquery filter together with a root predicate.

## SQL

```sql
SELECT o.order_number, o.customer_id, o.total
FROM orders AS o
WHERE o.customer_id IN (
  SELECT c.id
  FROM customers AS c
  WHERE c.tier = 'platinum'
)
  AND o.status = 'processing'
ORDER BY o.total DESC;
```

## Selecto

```elixir
platinum_customers =
  Selecto.configure!(customer_domain(), connection, adapter: SelectoDBPostgreSQL.Adapter, validate: false)
  |> Selecto.select(["id"])
  |> Selecto.filter({"tier", "platinum"})

query =
  Selecto.configure!(order_domain_with_customer_join(), connection, adapter: SelectoDBPostgreSQL.Adapter, validate: false)
  |> Selecto.select(["order_number", "customer_id", "total"])
  |> Selecto.filter({"customer_id", {:subquery, :in, platinum_customers}})
  |> Selecto.filter({"status", "processing"})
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
|> Selecto.filter(eq("customer_id", {:subquery, :in, customer_id_subquery_by_tier("platinum")}))
|> Selecto.filter(eq("status", "processing"))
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

**Params:** `["platinum", "processing"]`

## Expected SQL Shape

- includes keyword: ` in (`
- includes keyword: `$1`
- includes keyword: `where`
- includes keyword: `order by`

## Notes

- Uses a constructed Selecto subquery instead of embedding SQL text.
- Combining root and subquery predicates captures common reporting patterns.
