# Q003 Retarget With IN Strategy

## Metadata

- Source: Selecto Retarget Tests
- Source URL: https://github.com/seeken/selecto
- Source License: MIT
- Dialect: postgres
- Tags: shaping, retarget, in-subquery

## Problem

Retarget an event-filtered query to its attendees' orders using the IN-subquery strategy.

## SQL

```sql
SELECT o.product_name, o.quantity
FROM orders AS o
WHERE o.order_id IN (
  SELECT DISTINCT o2.order_id
  FROM events AS e
  INNER JOIN attendees AS a ON a.event_id = e.event_id
  INNER JOIN orders AS o2 ON o2.attendee_id = a.attendee_id
  WHERE e.event_id = 2000
);
```

## Selecto

```elixir
defmodule Patterns.QueryShaping.Q003RetargetWithInStrategy do
  @moduledoc """
  The orders of one event's attendees, chosen by an IN subquery.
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
    |> Selecto.filter({"event_id", 2000})
    |> Selecto.retarget("attendees.orders", strategy: :in)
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
|> Selecto.filter(eq("event_id", 2000))
|> Selecto.retarget("attendees.orders", strategy: :in)
|> Selecto.select(["product_name", "quantity"])
```

## Selecto Yielded SQL

```sql
select selecto_root.product_name, selecto_root.quantity
        from orders selecto_root
        where (( selecto_root.order_id in (
        select orders.order_id
        from events subq_root_events left join attendees attendees on attendees.event_id = subq_root_events.event_id left join orders orders on orders.attendee_id = attendees.attendee_id
        where (( subq_root_events.event_id = $1 ))
      ) ))
```

**Params:** `[2000]`

## Expected SQL Shape

- includes keyword: `from orders`
- includes keyword: ` in (`
- includes keyword: `from events`
- includes keyword: `join attendees`

## Notes

- `strategy: :in` is the default. It keeps the target rows whose primary key
  is in the set the context query selects through the join path.
- The context is the original query's joined read under all of its filters,
  including required filters, so a filter on `attendees` would narrow the
  result to those attendees' orders.
- The target must be table-backed and list its primary key in `fields`.
