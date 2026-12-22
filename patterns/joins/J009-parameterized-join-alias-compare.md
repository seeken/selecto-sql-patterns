# J009 Parameterized Join Alias Compare

## Metadata

- Source: PostgreSQL Exercises
- Source URL: https://github.com/AlisdairO/pgexercises
- Source License: BSD-style
- Dialect: postgres
- Tags: joins, parameterized-join, aliasing

## Problem

Join the same relationship twice and project both aliases side by side.

## SQL

```sql
SELECT
  o.order_number,
  c_a.name AS alias_a_name,
  c_b.tier AS alias_b_tier
FROM orders AS o
LEFT JOIN customers AS c_a ON c_a.id = o.customer_id
LEFT JOIN customers AS c_b ON c_b.id = o.customer_id;
```

## Selecto

Shared domain configuration: [Join Domain Configuration](./DOMAIN_CONFIGURATION.md).

```elixir
defmodule Patterns.Joins.J009ParameterizedJoinAliasCompare do
  @moduledoc """
  Each order with two columns read through two joins to its customer.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :customer_id],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        customer_id: %{type: :integer}
      },
      associations: %{
        customer_a: %{
          queryable: :customers,
          field: :customer_a,
          owner_key: :customer_id,
          related_key: :id
        },
        customer_b: %{
          queryable: :customers,
          field: :customer_b,
          owner_key: :customer_id,
          related_key: :id
        }
      }
    },
    schemas: %{
      customers: %{
        source_table: "customers",
        primary_key: :id,
        fields: [:id, :name, :tier],
        redact_fields: [],
        columns: %{id: %{type: :integer}, name: %{type: :string}, tier: %{type: :string}},
        associations: %{}
      }
    },
    joins: %{
      customer_a: %{type: :left, name: "customer_a"},
      customer_b: %{type: :left, name: "customer_b"}
    }
  }

  def query(session) do
    session
    |> Repo.from(:orders)
    |> Repo.select([
      "order_number",
      Expr.as("customer_a.name", "customer_a_name"),
      Expr.as("customer_b.tier", "customer_b_tier")
    ])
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

Selecto.configure!(order_domain_with_customer_join(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.join_parameterize(:customer, "alias_a")
|> Selecto.join_parameterize(:customer, "alias_b")
|> Selecto.select(["order_number", "customer:alias_a.name", "customer:alias_b.tier"])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, "customer:alias_a"."name", "customer:alias_b".tier
        from orders selecto_root left join customers "customer:alias_a" on "customer:alias_a".id = selecto_root.customer_id left join customers "customer:alias_b" on "customer:alias_b".id = selecto_root.customer_id
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `left join`
- includes keyword: `customer:alias_a`
- includes keyword: `customer:alias_b`

## Notes

- Parameterized joins let one association be reused multiple times safely.
- Alias-scoped dot paths avoid field collisions in projections.

## References

- [Join Domain Configuration](./DOMAIN_CONFIGURATION.md)
