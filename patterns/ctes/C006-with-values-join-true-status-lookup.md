# C006 With Values Join True Status Lookup

## Metadata

- Source: PostgreSQL Tutorial
- Source URL: https://www.postgresql.org/docs/current/tutorial-sql.html
- Source License: PostgreSQL License
- Dialect: postgres
- Tags: cte, with-values, inferred-join, lookup

## Problem

Create an inline status lookup and infer join keys with `join: true`.

## SQL

```sql
WITH status_labels (status, status_label) AS (
  VALUES
    ('processing', 'In Progress'),
    ('shipped', 'In Transit')
)
SELECT o.order_number, sl.status_label
FROM orders AS o
LEFT JOIN status_labels AS sl ON sl.status = o.status;
```

## Selecto

```elixir
defmodule Patterns.Ctes.C006WithValuesJoinTrueStatusLookup do
  @moduledoc """
  Status labels from a VALUES list whose join keys Selecto infers.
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
        ["shipped", "In Transit"]
      ],
      columns: ["status", "status_label"],
      as: "status_labels",
      join: true
    )
    |> Selecto.select(["order_number", "status_labels.status_label"])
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
|> Selecto.with_values([["processing", "In Progress"], ["shipped", "In Transit"]],
  columns: ["status", "status_label"],
  as: "status_labels",
  join: true
)
|> Selecto.select(["order_number", "status_labels.status_label"])
```

## Selecto Yielded SQL

```sql
WITH status_labels ("status", "status_label") AS (VALUES ('processing', 'In Progress'), ('shipped', 'In Transit'))

        select selecto_root.order_number, status_labels.status_label
        from orders selecto_root left join status_labels status_labels on status_labels.status = selecto_root.status
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `with`
- includes keyword: `values`
- includes keyword: `left join`
- includes keyword: `status_labels`

## Notes

- `join: true` infers owner/related keys from the first declared `VALUES` column.
- Useful for compact enum label enrichment without physical tables.
