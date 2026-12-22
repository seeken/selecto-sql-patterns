# Q006 Query-Member Shape Preset

## Metadata

- Source: Selecto Query Members Tests
- Source URL: https://github.com/seeken/selecto
- Source License: MIT
- Dialect: postgres
- Tags: shaping, query-members, subquery-preset

## Problem

Apply a preconfigured domain query member to shape output without rebuilding join logic inline.

## SQL

```sql
SELECT c.name, c.tier, pom.order_number
FROM customers AS c
LEFT JOIN (
  SELECT o.customer_id, o.order_number, o.total
  FROM orders AS o
  WHERE o.status = 'processing'
) AS pom ON pom.customer_id = c.id
ORDER BY c.name ASC;
```

## Selecto

```elixir
defmodule Patterns.QueryShaping.Q006QueryMemberShapePreset do
  @moduledoc """
  A join that the domain declares as a query member.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :customer_id, :order_number, :status],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        customer_id: %{type: :integer},
        order_number: %{type: :string},
        status: %{type: :string}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for query members, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)
    {:ok, customers} = Session.engine(session, customers(orders))

    customers
    |> Selecto.with_subquery(:processing_orders)
    |> Selecto.select(["name", "tier", "processing_orders.order_number"])
    |> Selecto.order_by({"name", :asc})
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end

  # The member's query reads another domain, so the domain is built around it.
  defp customers(orders) do
    %{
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
      joins: %{},
      query_members: %{
        subqueries: %{
          processing_orders: %{
            query: fn _customers ->
              orders
              |> Selecto.select(["customer_id", "order_number"])
              |> Selecto.filter({"status", "processing"})
            end,
            type: :left,
            on: [%{left: "id", right: "customer_id"}]
          }
        }
      }
    }
  end
end
```

## Selecto Expr

```elixir
import Kernel, except: [in: 2, not: 1]
import Selecto.Expr

Selecto.configure!(customer_domain_with_shape_members(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.with_subquery(:processing_orders_member)
|> Selecto.select(["name", "tier", "processing_orders_member.order_number"])
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name", selecto_root.tier, processing_orders_member.order_number
        from customers selecto_root left join (
        select subq_root_orders_processing_orders_member.customer_id, subq_root_orders_processing_orders_member.order_number, subq_root_orders_processing_orders_member.total
        from orders subq_root_orders_processing_orders_member
        where (( subq_root_orders_processing_orders_member.status = $1 ))
      ) processing_orders_member on selecto_root.id = processing_orders_member.customer_id
        order by selecto_root."name" asc
```

**Params:** `["processing"]`

## Expected SQL Shape

- includes keyword: `left join`
- includes keyword: `processing_orders_member`
- includes keyword: `from customers`
- includes keyword: `order by`

## Notes

- Named query members reduce repeated shaping boilerplate.
- Domain-owned presets keep cross-query behavior consistent.
