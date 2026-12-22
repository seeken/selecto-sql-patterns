# C008 With Values Manual Join

## Metadata

- Source: PostgreSQL Tutorial
- Source URL: https://www.postgresql.org/docs/current/tutorial-sql.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: cte, with-values, manual-join

## Problem

Create an inline lookup via `VALUES` and join it manually with `Selecto.join/3`.

## SQL

```sql
WITH status_labels (status, status_label) AS (
  VALUES
    ('processing', 'In Progress'),
    ('shipped', 'In Transit'),
    ('delivered', 'Completed')
)
SELECT o.order_number, o.status, sl.status_label
FROM orders AS o
LEFT JOIN status_labels AS sl ON sl.status = o.status;
```

## Selecto

```elixir
defmodule Patterns.Ctes.C008WithValuesManualJoin do
  @moduledoc """
  Status labels from a VALUES list, joined by hand.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :status],
      redact_fields: [],
      columns: %{id: %{type: :integer}, order_number: %{type: :string}, status: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for VALUES lists, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.with_values(
      [
        ["processing", "In Progress"],
        ["shipped", "In Transit"],
        ["delivered", "Completed"]
      ],
      columns: ["status", "status_label"],
      as: "status_labels"
    )
    |> Selecto.join(:status_labels,
      source: "status_labels",
      type: :left,
      owner_key: :status,
      related_key: :status,
      fields: %{status: %{type: :string}, status_label: %{type: :string}}
    )
    |> Selecto.select(["order_number", "status", "status_labels.status_label"])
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

Selecto.configure!(order_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.with_values(
  [["processing", "In Progress"], ["shipped", "In Transit"], ["delivered", "Completed"]],
  columns: ["status", "status_label"],
  as: "status_labels"
)
|> Selecto.join(:status_labels,
  source: "status_labels",
  type: :left,
  owner_key: :status,
  related_key: :status,
  fields: %{status: %{type: :string}, status_label: %{type: :string}}
)
|> Selecto.select(["order_number", "status", "status_labels.status_label"])
```

## Selecto Yielded SQL

```sql
WITH status_labels ("status", "status_label") AS (VALUES ('processing', 'In Progress'), ('shipped', 'In Transit'), ('delivered', 'Completed'))

        select selecto_root.order_number, selecto_root.status, status_labels.status_label
        from orders selecto_root left join status_labels status_labels on status_labels.status = selecto_root.status
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `with`
- includes keyword: `values`
- includes keyword: `left join`
- includes keyword: `status_labels`

## Notes

- Useful when you need full control over join options instead of auto-join.
- Supports additional join metadata via explicit `fields` declarations.
