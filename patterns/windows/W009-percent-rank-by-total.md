# W009 Percent Rank By Total

## Metadata

- Source: Structured Query Language (Wikibooks)
- Source URL: https://en.wikibooks.org/wiki/Structured_Query_Language/Window_functions
- Source License: CC BY-SA 4.0
- Dialect: postgres
- Tags: windows, percent-rank, ranking

## Problem

Compute relative order-total rank as a percent scale across all rows.

## SQL

```sql
SELECT
  o.order_number,
  o.total,
  PERCENT_RANK() OVER (ORDER BY o.total DESC) AS total_percent_rank
FROM orders AS o;
```

## Selecto

```elixir
defmodule Patterns.Windows.W009PercentRankByTotal do
  @moduledoc """
  Each order with the relative rank of its total, from 0 to 1.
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

  # Selecto.Repo has no builder for window functions, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["order_number", "total"])
    |> Selecto.window_function(:percent_rank, [],
      over: [order_by: [{"total", :desc}]],
      as: "total_percent_rank"
    )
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
|> Selecto.select(["order_number", "total"])
|> Selecto.window_function(:percent_rank, [],
  over: [order_by: [desc("total")]],
  as: "total_percent_rank"
)
```

## Selecto Yielded SQL

```sql
select selecto_root.order_number, selecto_root.total, PERCENT_RANK() OVER (ORDER BY selecto_root.total DESC) AS total_percent_rank
        from orders selecto_root
```

**Params:** `[]`

## Expected SQL Shape

- includes keyword: `select`
- includes keyword: `percent_rank`
- includes keyword: `over`
- includes keyword: `order by`

## Notes

- `PERCENT_RANK` is useful for percentile-style segmentation.
- Unlike discrete ranks, this yields a normalized 0..1 measure.
