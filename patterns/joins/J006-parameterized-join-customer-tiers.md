# J006 Parameterized Join Customer Tiers

## Metadata

- Source: PostgreSQL Exercises
- Source URL: https://github.com/AlisdairO/pgexercises
- Source License: BSD-style
- Dialect: postgres
- Tags: joins, parameterized-join, aliasing, comparison

## Problem

Join the same customer relationship twice with different tier constraints.

## SQL

```sql
SELECT
  o.order_number,
  c_premium.name AS premium_customer,
  c_standard.name AS standard_customer
FROM orders AS o
LEFT JOIN customers AS c_premium
  ON c_premium.id = o.customer_id AND c_premium.tier = 'premium'
LEFT JOIN customers AS c_standard
  ON c_standard.id = o.customer_id AND c_standard.tier = 'standard';
```

## Selecto

Shared domain configuration: [Join Domain Configuration](./DOMAIN_CONFIGURATION.md).

```elixir
defmodule Patterns.Joins.J006ParameterizedJoinCustomerTiers do
  @moduledoc """
  Each order with its customer's name in a premium or a standard column.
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
        premium_customer: %{
          queryable: :customers,
          field: :premium_customer,
          owner_key: :customer_id,
          related_key: :id,
          where: %{tier: "premium"}
        },
        standard_customer: %{
          queryable: :customers,
          field: :standard_customer,
          owner_key: :customer_id,
          related_key: :id,
          where: %{tier: "standard"}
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
      premium_customer: %{type: :left, name: "premium_customer"},
      standard_customer: %{type: :left, name: "standard_customer"}
    }
  }

  def query(session) do
    session
    |> Repo.from(:orders)
    |> Repo.select([
      "order_number",
      Expr.as("premium_customer.name", "premium_name"),
      Expr.as("standard_customer.name", "standard_name")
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

Selecto.configure!(order_domain_with_customer_join_filter(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.join_parameterize(:customer, "tier_premium", tier: "premium")
|> Selecto.join_parameterize(:customer, "tier_standard", tier: "standard")
|> Selecto.select(["order_number", "customer:tier_premium.name", "customer:tier_standard.name"])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, "customer:tier_premium"."name", "customer:tier_standard"."name"
        from orders selecto_root left join customers "customer:tier_premium" on "customer:tier_premium".id = selecto_root.customer_id and  "customer:tier_premium".tier = $1  left join customers "customer:tier_standard" on "customer:tier_standard".id = selecto_root.customer_id and  "customer:tier_standard".tier = $2
```

**Params:** `["premium", "standard"]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `left join`
- includes keyword: `and`
- includes keyword: `customer:tier_premium`

## Notes

- Parameterized joins allow multiple instances of one association.
- Filters are applied in each join `ON` clause with proper bind parameters.

## References

- [Join Domain Configuration](./DOMAIN_CONFIGURATION.md)
