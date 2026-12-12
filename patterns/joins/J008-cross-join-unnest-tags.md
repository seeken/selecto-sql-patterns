# J008 Cross Join Unnest Tags

## Metadata

- Source: PostgreSQL Tutorial
- Source URL: https://www.postgresql.org/docs/current/tutorial-sql.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: joins, cross-join, lateral, unnest

## Problem

Expand each product tag array into one row per tag.

## SQL

```sql
SELECT p.name, t.product_tag
FROM products AS p
CROSS JOIN LATERAL UNNEST(p.tags) AS t(product_tag)
WHERE p.active = TRUE;
```

## Selecto

```elixir
query =
  Selecto.configure!(product_domain(), connection, adapter: SelectoDBPostgreSQL.Adapter, validate: false)
  |> Selecto.unnest("tags", as: "product_tag")
  |> Selecto.select([
    "name",
    "product_tag"
  ])
  |> Selecto.filter({"active", true})

{sql, params} = Selecto.to_sql(query)
```

## Selecto Expr

```elixir
import Kernel, except: [in: 2, not: 1]
import Selecto.Expr

Selecto.configure!(product_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.unnest("tags", as: "product_tag")
|> Selecto.select(["name", "product_tag"])
|> Selecto.filter(eq("active", true))
```

## Selecto Yielded SQL

```sql
select selecto_root."name", product_tag."value"
        from products selecto_root CROSS JOIN LATERAL UNNEST(selecto_root.tags) AS product_tag("value")
        where (( selecto_root.active = $1 ))
```

**Params:** `[true]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `cross join lateral unnest`
- includes keyword: `where`
- includes keyword: `active`

## Notes

- Uses `Selecto.unnest/3` which emits a `CROSS JOIN LATERAL UNNEST(...)` clause.
- Registers the UNNEST alias as a selectable field, so no raw selector is needed.
- Helpful for faceting/tag analytics from array-backed columns.
