# Q009 View-Backed Domain Source

## Metadata

- Source: Selecto Views Support
- Source URL: https://github.com/seeken/selecto
- Source License: MIT
- Dialect: postgres
- Tags: shaping, view-backed-domain, source-kind, readonly, sigil

## Problem

Query a read-only reporting relation backed by a database view without changing
the normal Selecto query pipeline.

## SQL

```sql
SELECT ac.customer_id, ac.name, ac.tier
FROM active_customers_view AS ac
WHERE ac.tier = 'premium'
ORDER BY ac.name ASC;
```

## Selecto

```elixir
defmodule Patterns.QueryShaping.Q009ViewBackedDomainSource do
  @moduledoc """
  Premium customers read from a database view.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo
  alias Selecto.Repo.Session

  domain :active_customers, %{
    name: "Active customers view",
    source: %{
      source_table: "active_customers_view",
      primary_key: :customer_id,
      fields: [:customer_id, :name, :tier],
      redact_fields: [],
      columns: %{customer_id: %{type: :integer}, name: %{type: :string}, tier: %{type: :string}},
      associations: %{},
      source_kind: :view,
      readonly: true
    },
    schemas: %{},
    joins: %{}
  }

  def query(session) do
    session
    |> Repo.from(:active_customers)
    |> Repo.select(["customer_id", "name", "tier"])
    |> Repo.where(tier: "premium")
    |> Repo.order_by("name")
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

customer_tier = "premium"

Selecto.configure!(active_customer_view_domain(), connection,
  adapter: SelectoDBPostgreSQL.Adapter,
  validate: false
)
|> Selecto.select(["customer_id", "name", "tier"])
|> Selecto.filter(~SELECTO"tier == ^customer_tier")
|> Selecto.order_by([asc("name")])
```

## Selecto Yielded SQL

```sql
select selecto_root.customer_id, selecto_root."name", selecto_root.tier
        from active_customers_view selecto_root
        where (( selecto_root.tier = $1 ))

        order by selecto_root."name" asc
```

**Params:** `["premium"]`

## Expected SQL Shape

- includes keyword: `from active_customers_view`
- includes keyword: `where`
- includes keyword: `tier`
- includes keyword: `order by`

## Notes

- `source_kind: :view` and `readonly: true` change domain metadata, not the
  normal query-building surface.
- The `~SELECTO` sigil is a good fit when the view-backed example is mainly
  about readable filter authoring.
- Real apps may also point at schema-qualified view names when the configured
  adapter/name-validation path allows them.
