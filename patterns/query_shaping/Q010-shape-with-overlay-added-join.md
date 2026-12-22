# Q010 Shape With Overlay-Added Join

## Metadata

- Source: Selecto Overlay DSL
- Source URL: https://github.com/seeken/selecto
- Source License: MIT
- Dialect: postgres
- Tags: shaping, overlay, join, overlay-dsl

## Problem

Add a customer join through an overlay layer so a generated base domain can pick
up related fields without rewriting the base config.

## SQL

```sql
SELECT o.order_number, o.status, c.name
FROM orders AS o
LEFT JOIN customers AS c ON c.id = o.customer_id
ORDER BY o.order_number ASC;
```

## Selecto

```elixir
defmodule Patterns.QueryShaping.Q010ShapeWithOverlayAddedJoin do
  @moduledoc """
  A base domain that an overlay extends with a join.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo
  alias Selecto.Repo.Session

  @base %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :status, :customer_id],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        status: %{type: :string},
        customer_id: %{type: :integer}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  @overlay %{
    source: %{
      associations: %{
        customer: %{
          queryable: :customers,
          field: :customer,
          owner_key: :customer_id,
          related_key: :id
        }
      }
    },
    schemas: %{
      customers: %{
        source_table: "customers",
        primary_key: :id,
        fields: [:id, :name],
        redact_fields: [],
        columns: %{id: %{type: :integer}, name: %{type: :string}},
        associations: %{}
      }
    },
    joins: %{customer: %{type: :left, name: "customer"}}
  }

  domain :orders, Selecto.Config.Overlay.merge(@base, @overlay)

  def query(session) do
    session
    |> Repo.from(:orders)
    |> Repo.select(["order_number", "status", Expr.as("customer.name", "customer_name")])
    |> Repo.order_by("order_number")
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

Selecto.configure!(order_domain_with_overlay_customer_join(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["order_number", "status", "customer.name"])
|> Selecto.order_by([asc("order_number")])
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, selecto_root.status, customer."name"
        from orders selecto_root left join customers customer on customer.id = selecto_root.customer_id
        order by selecto_root.order_number asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `from orders`
- includes keyword: `left join`
- includes keyword: `customers customer`
- includes keyword: `order by`

## Notes

- The base domain only needs the root `customer_id`; the overlay supplies the
  source association, schema entry, and join definition.
- This keeps generator-owned base domains stable while still letting app-owned
  reporting joins evolve.
