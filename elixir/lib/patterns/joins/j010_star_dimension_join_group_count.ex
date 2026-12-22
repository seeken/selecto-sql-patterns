defmodule Patterns.Joins.J010StarDimensionJoinGroupCount do
  @moduledoc """
  Orders counted by the name in the customer dimension.
  """

  use Selecto.Repo.Registry

  alias Selecto.Expr
  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :customer_id],
      redact_fields: [],
      columns: %{id: %{type: :integer}, customer_id: %{type: :integer}},
      associations: %{
        customer: %{
          queryable: :customers,
          field: :customer,
          owner_key: :customer_id,
          related_key: :id
        }
      }
    },
    schemas: %{
      customers: %{
        source_table: "customers",
        primary_key: :id,
        fields: [:id, :name],
        redact_fields: [],
        columns: %{id: %{type: :integer}, name: %{type: :string}},
        associations: %{}
      }
    },
    joins: %{customer: %{type: :star_dimension, name: "customer", display_field: :name}}
  }

  # Selecto.Repo has no builder for grouped rows, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.select(["customer.name", Expr.as(Expr.count("*"), "order_count")])
    |> Selecto.group_by(["customer.name"])
    |> Selecto.order_by(Expr.asc_nulls_last("customer.name"))
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
