defmodule Patterns.QueryShaping.Q007ShapeWithCteHandoff do
  @moduledoc """
  A named CTE and an association in one projection.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :customer_id, :status, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        customer_id: %{type: :integer},
        status: %{type: :string},
        total: %{type: :decimal}
      },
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
      },
      delivered_orders: %{
        source_table: "orders",
        primary_key: :id,
        fields: [:id, :status, :total],
        redact_fields: [],
        columns: %{id: %{type: :integer}, status: %{type: :string}, total: %{type: :decimal}},
        associations: %{}
      }
    },
    joins: %{customer: %{type: :left, name: "customer"}},
    query_members: %{
      ctes: %{
        delivered_totals: %{
          source: :delivered_orders,
          query: %{select: ["id", "total"], filter: ["eq", "status", "delivered"]},
          join: %{owner_key: :id, related_key: :id, type: :left}
        }
      }
    }
  }

  # Selecto.Repo has no builder for query members, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)

    orders
    |> Selecto.with_cte(:delivered_totals)
    |> Selecto.select(["order_number", "customer.name", "delivered_totals.total"])
    |> Selecto.order_by({"order_number", :asc})
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
