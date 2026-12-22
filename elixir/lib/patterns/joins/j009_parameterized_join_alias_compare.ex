defmodule Patterns.Joins.J009ParameterizedJoinAliasCompare do
  @moduledoc """
  Each order with two columns read through two joins to its customer.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :customer_id],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        customer_id: %{type: :integer}
      },
      associations: %{
        customer_a: %{
          queryable: :customers,
          field: :customer_a,
          owner_key: :customer_id,
          related_key: :id
        },
        customer_b: %{
          queryable: :customers,
          field: :customer_b,
          owner_key: :customer_id,
          related_key: :id
        }
      }
    },
    schemas: %{
      customers: %{
        source_table: "customers",
        primary_key: :id,
        fields: [:id, :name, :tier],
        redact_fields: [],
        columns: %{id: %{type: :integer}, name: %{type: :string}, tier: %{type: :string}},
        associations: %{}
      }
    },
    joins: %{
      customer_a: %{type: :left, name: "customer_a"},
      customer_b: %{type: :left, name: "customer_b"}
    }
  }

  def query(session) do
    session
    |> Repo.from(:orders)
    |> Repo.select([
      "order_number",
      Expr.as("customer_a.name", "customer_a_name"),
      Expr.as("customer_b.tier", "customer_b_tier")
    ])
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Repo.rows()
  end
end
