# Q005 Count-Only Correlated Subselect

## Metadata

- Source: Selecto Subselect Integration Tests
- Source URL: https://github.com/seeken/selecto
- Source License: MIT
- Dialect: postgres
- Tags: shaping, subselect, count

## Problem

Return attendee rows with a correlated count of related orders.

## SQL

```sql
SELECT a.name,
       a.email,
       (
         SELECT COUNT(o.order_id)
         FROM orders AS o
         WHERE o.attendee_id = a.attendee_id
       ) AS order_count
FROM attendees AS a
ORDER BY a.name ASC;
```

## Selecto

```elixir
defmodule Patterns.QueryShaping.Q005CountOnlyCorrelatedSubselect do
  @moduledoc """
  Each attendee with the number of their orders.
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
        fields: [:order_id, :attendee_id],
        redact_fields: [],
        columns: %{order_id: %{type: :integer}, attendee_id: %{type: :integer}},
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
      %{fields: ["order_id"], target_schema: :orders, format: :count, alias: "order_count"}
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
  %{fields: ["order_id"], target_schema: :orders, format: :count, alias: "order_count"}
])
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root."name", selecto_root.email, (SELECT count(*) FROM orders sub_orders WHERE sub_orders.attendee_id = selecto_root.attendee_id) AS order_count
        from attendees selecto_root
        order by selecto_root."name" asc
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `count(`
- includes keyword: `order_count`
- includes keyword: `from orders`
- includes keyword: `where`

## Notes

- Count-only subselects avoid join fanout while still exposing relationship size.
- This is useful for badges, summaries, and sorting by child-record count.
