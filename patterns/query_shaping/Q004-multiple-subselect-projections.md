# Q004 Multiple Subselect Projections

## Metadata

- Source: Selecto Subselect Integration Tests
- Source URL: https://github.com/seeken/selecto
- Source License: MIT
- Dialect: postgres
- Tags: shaping, subselect, json-agg, array-agg

## Problem

Return attendee rows with two correlated subselect outputs: JSON product names and array-aggregated quantities.

## SQL

```sql
SELECT a.name,
       a.email,
       (
         SELECT json_agg(o.product_name)
         FROM orders AS o
         WHERE o.attendee_id = a.attendee_id
       ) AS products,
       (
         SELECT array_agg(o.quantity)
         FROM orders AS o
         WHERE o.attendee_id = a.attendee_id
       ) AS quantities
FROM attendees AS a
ORDER BY a.name ASC;
```

## Selecto

```elixir
defmodule Patterns.QueryShaping.Q004MultipleSubselectProjections do
  @moduledoc """
  Each attendee with the products and the quantities they ordered, in two columns.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :attendees, %{
    name: "Attendees",
    source: %{
      source_table: "attendees",
      primary_key: :attendee_id,
      fields: [:attendee_id, :name, :email],
      redact_fields: [],
      columns: %{attendee_id: %{type: :integer}, name: %{type: :string}, email: %{type: :string}},
      associations: %{
        orders: %{
          queryable: :orders,
          field: :orders,
          owner_key: :attendee_id,
          related_key: :attendee_id
        }
      }
    },
    schemas: %{
      orders: %{
        source_table: "orders",
        primary_key: :order_id,
        fields: [:order_id, :attendee_id, :product_name, :quantity],
        redact_fields: [],
        columns: %{
          order_id: %{type: :integer},
          attendee_id: %{type: :integer},
          product_name: %{type: :string},
          quantity: %{type: :integer}
        },
        associations: %{}
      }
    },
    joins: %{orders: %{type: :left, name: "orders"}}
  }

  # Selecto.Repo has no builder for correlated subselects, so this uses the session's engine.
  def query(session) do
    {:ok, attendees} = Session.engine(session, :attendees)

    attendees
    |> Selecto.select(["name", "email"])
    |> Selecto.subselect([
      %{fields: ["product_name"], target_schema: :orders, format: :json_agg, alias: "products"},
      %{fields: ["quantity"], target_schema: :orders, format: :array_agg, alias: "quantities"}
    ])
    |> Selecto.order_by({"name", :asc})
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

Selecto.configure!(attendee_domain_with_orders_join(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["name", "email"])
|> Selecto.subselect([
  %{fields: ["product_name"], target_schema: :orders, format: :json_agg, alias: "products"},
  %{fields: ["quantity"], target_schema: :orders, format: :array_agg, alias: "quantities"}
])
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name", selecto_root.email, (SELECT json_agg(sub_orders.product_name) FROM orders sub_orders WHERE sub_orders.attendee_id = selecto_root.attendee_id) AS products, (SELECT ARRAY_AGG(sub_orders.quantity) FROM orders sub_orders WHERE sub_orders.attendee_id = selecto_root.attendee_id) AS quantities
        from attendees selecto_root
        order by selecto_root."name" asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `json_agg`
- includes keyword: `array_agg`
- includes keyword: `products`
- includes keyword: `quantities`

## Notes

- Multiple `subselect` specs let you project distinct related summaries together.
- This avoids extra post-processing passes in application code.
