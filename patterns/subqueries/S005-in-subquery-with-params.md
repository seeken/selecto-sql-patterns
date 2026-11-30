# S005 In Subquery With Params

## Metadata

- Source: SQL Notes for Professionals
- Source URL: http://goalkicker.com/SQLBook/
- Source License: CC BY-SA (Stack Overflow Documentation derivative)
- Dialect: postgres
- Tags: subquery, in, parameters, filtering

## Problem

Use a parameterized `IN` subquery to filter orders by customer tier.

## SQL

```sql
SELECT o.order_number, o.customer_id, o.total
FROM orders AS o
WHERE o.customer_id IN (
  SELECT c.id
  FROM customers AS c
  WHERE c.tier = $1
)
ORDER BY o.total DESC;
```

## Selecto

```elixir
silver_customers =
  Selecto.configure!(customer_domain(), connection, adapter: SelectoDBPostgreSQL.Adapter, validate: false)
  |> Selecto.select(["id"])
  |> Selecto.filter({"tier", "silver"})

query =
  Selecto.configure!(order_domain_with_customer_join(), connection, adapter: SelectoDBPostgreSQL.Adapter, validate: false)
  |> Selecto.select(["order_number", "customer_id", "total"])
  |> Selecto.filter({"customer_id", {:subquery, :in, silver_customers}})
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
|> Selecto.filter(eq("customer_id", {:subquery, :in, customer_id_subquery_by_tier("silver")}))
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
      ) ))

        order by selecto_root.total desc
```

**Params:** `["silver"]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `in (`
- includes keyword: `$1`
- includes keyword: `order by`

## Notes

- Subquery parameters are appended after outer-query parameters in placeholder order.
- Uses a composed Selecto subquery instead of embedding raw SQL text.
- This approach supports safe migration from hand-written SQL to Selecto.
