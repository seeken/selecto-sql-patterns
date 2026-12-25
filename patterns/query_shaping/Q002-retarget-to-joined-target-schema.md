# Q002 Retarget To Joined Target Schema

## Metadata

- Source: Selecto Retarget Tests
- Source URL: https://github.com/seeken/selecto
- Source License: MIT
- Dialect: postgres
- Tags: shaping, retarget, exists, retargeting

## Problem

Filter events, then retarget the query to the orders their attendees placed and select order columns.

## SQL

```sql
SELECT o.product_name, o.quantity
FROM orders AS o
WHERE EXISTS (
  SELECT 1
  FROM events AS e
  INNER JOIN attendees AS a ON a.event_id = e.event_id
  INNER JOIN orders AS o2 ON o2.attendee_id = a.attendee_id
  WHERE o2.order_id = o.order_id
    AND e.event_id = 1000
);
```

## Selecto

```elixir
defmodule Patterns.QueryShaping.Q002RetargetToJoinedTargetSchema do
  @moduledoc """
  The orders that the attendees of one event placed.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :events, %{
    name: "Events",
    source: %{
      source_table: "events",
      primary_key: :event_id,
      fields: [:event_id],
      redact_fields: [],
      columns: %{event_id: %{type: :integer}},
      associations: %{
        attendees: %{
          queryable: :attendees,
          field: :attendees,
          owner_key: :event_id,
          related_key: :event_id
        }
      }
    },
    schemas: %{
      attendees: %{
        source_table: "attendees",
        primary_key: :attendee_id,
        fields: [:attendee_id, :event_id],
        redact_fields: [],
        columns: %{attendee_id: %{type: :integer}, event_id: %{type: :integer}},
        associations: %{
          orders: %{
            queryable: :orders,
            field: :orders,
            owner_key: :attendee_id,
            related_key: :attendee_id
          }
        }
      },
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
    joins: %{
      attendees: %{
        type: :left,
        name: "attendees",
        joins: %{orders: %{type: :left, name: "orders"}}
      }
    }
  }

  # Selecto.Repo has no builder for retargeting, so this uses the session's engine.
  def query(session) do
    {:ok, events} = Session.engine(session, :events)

    events
    |> Selecto.filter({"event_id", 1000})
    |> Selecto.retarget("attendees.orders", strategy: :exists)
    |> Selecto.select(["product_name", "quantity"])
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

Selecto.configure!(event_retarget_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.filter(eq("event_id", 1000))
|> Selecto.retarget("attendees.orders", strategy: :exists)
|> Selecto.select(["product_name", "quantity"])
```

## Selecto Yielded SQL

```sql
select selecto_root.product_name, selecto_root.quantity
        from orders selecto_root
        where (( exists (select 1 from (
        select orders.order_id
        from events selecto_root left join attendees attendees on attendees.event_id = selecto_root.event_id left join orders orders on orders.attendee_id = attendees.attendee_id
        where (( selecto_root.event_id = $1 ))
      ) selecto_retarget_context where selecto_retarget_context.order_id = selecto_root.order_id) ))
```

**Params:** `[1000]`

## Expected SQL Shape

- includes keyword: `from orders`
- includes keyword: `exists (`
- includes keyword: `selecto_retarget_context`
- includes keyword: `from events`

## Notes

- `retarget/3` returns a query rooted at the target join, named by its full
  path `"attendees.orders"`. Select, filter, and order after the retarget
  with target-relative names such as `"product_name"`.
- The filters set before the retarget become its context: the result is the
  distinct orders the original joined read reaches under those filters.
  Selections, ordering, grouping, and limits set before it are discarded.
- `strategy: :exists` correlates the target key with the context query as a
  derived table. It returns the same rows as the default `:in` strategy.
