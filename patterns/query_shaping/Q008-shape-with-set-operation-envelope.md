# Q008 Shape With Set-Operation Envelope

## Metadata

- Source: PostgreSQL Documentation
- Source URL: https://www.postgresql.org/docs/current/queries-union.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: shaping, set-operations, envelope

## Problem

Apply a set-operation envelope to shape which rows survive from merged sources.

## SQL

```sql
(
  (SELECT o.order_number, o.total FROM orders AS o)
  UNION ALL
  (SELECT ao.order_number, ao.total FROM archived_orders AS ao)
)
EXCEPT
(SELECT ao.order_number, ao.total FROM archived_orders AS ao);
```

## Selecto

```elixir
defmodule Patterns.QueryShaping.Q008ShapeWithSetOperationEnvelope do
  @moduledoc """
  Current and archived orders together, less the archived ones.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :total],
      redact_fields: [],
      columns: %{id: %{type: :integer}, order_number: %{type: :string}, total: %{type: :decimal}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  domain :archived_orders, %{
    name: "Archived orders",
    source: %{
      source_table: "archived_orders",
      primary_key: :id,
      fields: [:id, :order_number, :total],
      redact_fields: [],
      columns: %{id: %{type: :integer}, order_number: %{type: :string}, total: %{type: :decimal}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for set operations, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)
    {:ok, archived_orders} = Session.engine(session, :archived_orders)

    orders = Selecto.select(orders, ["order_number", "total"])
    archived_orders = Selecto.select(archived_orders, ["order_number", "total"])

    orders
    |> Selecto.union(archived_orders, all: true)
    |> Selecto.except(archived_orders)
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

current_orders =
  Selecto.configure!(order_domain(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(["order_number", "total"])

archived_orders =
  Selecto.configure!(archived_order_domain(), connection,
    adapter: SelectoDBPostgreSQL.Adapter,
    validate: false
  )
  |> Selecto.select(["order_number", "total"])

merged_orders = Selecto.union(current_orders, archived_orders, all: true)
Selecto.except(merged_orders, archived_orders)
```

## Selecto Yielded SQL

```sql
((
        select selecto_root.order_number, selecto_root.total
        from orders selecto_root)
UNION ALL
(
        select selecto_root.order_number, selecto_root.total
        from archived_orders selecto_root))
EXCEPT
(
        select selecto_root.order_number, selecto_root.total
        from archived_orders selecto_root)
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `union all`
- includes keyword: `except`
- includes keyword: `from archived_orders`
- includes keyword: `select`

## Notes

- Set-operation envelopes are useful for coarse shaping before downstream steps.
- Keep projection compatibility strict across all envelope branches.
