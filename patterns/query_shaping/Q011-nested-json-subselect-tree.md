# Q011 Nested JSON Subselect Tree

## Metadata

- Source: Selecto Subselect Integration Tests
- Source URL: https://github.com/seeken/selecto
- Source License: MIT
- Dialect: postgres
- Tags: shaping, subselect, json-agg, nested

## Problem

Return attendee rows with related orders, and include each order's line items as a nested JSON array.

## SQL

```sql
SELECT a.name,
       a.email,
       (
         SELECT json_agg(
           json_build_object(
             'product_name', o.product_name,
             'items',
             COALESCE(
               (
                 SELECT json_agg(json_build_object('sku', oi.sku, 'quantity', oi.quantity))
                 FROM order_items AS oi
                 WHERE oi.order_id = o.order_id
               ),
               '[]'::json
             )
           )
         )
         FROM orders AS o
         WHERE o.attendee_id = a.attendee_id
       ) AS orders
FROM attendees AS a
ORDER BY a.name ASC;
```

## Selecto

```elixir
defmodule Patterns.QueryShaping.Q011NestedJsonSubselectTree do
  @moduledoc """
  Each attendee with their orders, and in each order its items.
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
        fields: [:order_id, :attendee_id, :product_name],
        redact_fields: [],
        columns: %{
          order_id: %{type: :integer},
          attendee_id: %{type: :integer},
          product_name: %{type: :string}
        },
        associations: %{
          order_items: %{
            queryable: :order_items,
            field: :order_items,
            owner_key: :order_id,
            related_key: :order_id
          }
        }
      },
      order_items: %{
        source_table: "order_items",
        primary_key: :id,
        fields: [:id, :order_id, :sku, :quantity],
        redact_fields: [],
        columns: %{
          id: %{type: :integer},
          order_id: %{type: :integer},
          sku: %{type: :string},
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
      %{
        fields: ["product_name"],
        target_schema: :orders,
        format: :json_agg,
        alias: "orders",
        join_path: [:orders],
        nested: [
          %{
            key: "items",
            fields: ["sku", "quantity"],
            target_schema: :order_items,
            format: :json_agg,
            join_path: [:orders, :order_items]
          }
        ]
      }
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
  %{
    fields: ["product_name"],
    target_schema: :orders,
    format: :json_agg,
    alias: "orders",
    join_path: [:orders],
    nested: [
      %{
        key: "items",
        fields: ["sku", "quantity"],
        target_schema: :order_items,
        format: :json_agg,
        join_path: [:orders, :order_items]
      }
    ]
  }
])
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name", selecto_root.email, (SELECT json_agg(json_build_object('product_name', sub_orders.product_name, 'items', COALESCE((SELECT json_agg(json_build_object('sku', sub_orders_items.sku, 'quantity', sub_orders_items.quantity)) FROM order_items sub_orders_items WHERE sub_orders_items.order_id = sub_orders.order_id), '[]'::json))) FROM orders sub_orders WHERE sub_orders.attendee_id = selecto_root.attendee_id) AS orders
        from attendees selecto_root
        order by selecto_root."name" asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `json_agg`
- includes keyword: `'items'`
- includes keyword: `from order_items`
- includes keyword: `sub_orders_items`
- includes keyword: `order_id`

## Notes

- Child specs in `:nested` are rendered inside the parent JSON object.
- The child `join_path` is relative to the root path, so `[:orders, :order_items]` correlates line items to each order row.
