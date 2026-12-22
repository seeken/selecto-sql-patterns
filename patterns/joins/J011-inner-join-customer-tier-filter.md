# J011 Inner Join Customer Tier Filter

## Metadata

- Source: Database Design - 2nd Edition
- Source URL: https://opentextbc.ca/dbdesign01/
- Source License: CC BY 4.0
- Dialect: postgres
- Tags: joins, inner-join, filtering

## Problem

Return only orders whose customer appears in a tier-filtered customer subquery.

## SQL

```sql
SELECT o.order_number, gc.name, o.total
FROM orders AS o
INNER JOIN (
  SELECT c.id, c.name, c.tier
  FROM customers AS c
  WHERE c.tier = 'gold'
) AS gc ON o.customer_id = gc.id
ORDER BY o.order_number ASC;
```

## Selecto

Shared domain configuration: [Join Domain Configuration](./DOMAIN_CONFIGURATION.md).

```elixir
defmodule Patterns.Joins.J011InnerJoinCustomerTierFilter do
  @moduledoc """
  Orders joined to a subquery of the gold customers.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :customer_id, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        customer_id: %{type: :integer},
        total: %{type: :decimal}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  domain :customers, %{
    name: "Customers",
    source: %{
      source_table: "customers",
      primary_key: :id,
      fields: [:id, :name, :tier],
      redact_fields: [],
      columns: %{id: %{type: :integer}, name: %{type: :string}, tier: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for derived tables, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)
    {:ok, customers} = Session.engine(session, :customers)

    gold =
      customers
      |> Selecto.select(["id", "name", "tier"])
      |> Selecto.filter({"tier", "gold"})

    orders
    |> Selecto.join_subquery(:gold, gold,
      type: :inner,
      on: [%{left: "customer_id", right: "id"}]
    )
    |> Selecto.select(["order_number", "gold.name", "total"])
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

gold_customers =
  Selecto.configure!(customer_domain(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(["id", "name", "tier"])
  |> Selecto.filter(eq("tier", "gold"))

Selecto.configure!(order_domain_with_customer_join(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.join_subquery(:gold_customers, gold_customers,
  type: :inner,
  on: [%{left: "customer_id", right: "id"}]
)
|> Selecto.select(["order_number", "gold_customers.name", "total"])
|> Selecto.order_by([asc("order_number")])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, gold_customers."name", selecto_root.total
        from orders selecto_root inner join (
        select subq_root_customers_gold_customers.id, subq_root_customers_gold_customers."name", subq_root_customers_gold_customers.tier
        from customers subq_root_customers_gold_customers
        where (( subq_root_customers_gold_customers.tier = $1 ))
      ) gold_customers on selecto_root.customer_id = gold_customers.id
        order by selecto_root.order_number asc
```

**Params:** `["gold"]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `inner join`
- includes keyword: `where`
- includes keyword: `order by`

## Notes

- `join_subquery/4` keeps tier filtering isolated while preserving root query clarity.
- Inner joining the filtered subquery avoids scanning unrelated customer rows.

## References

- [Join Domain Configuration](./DOMAIN_CONFIGURATION.md)
