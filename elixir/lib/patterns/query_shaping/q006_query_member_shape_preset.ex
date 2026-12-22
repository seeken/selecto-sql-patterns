defmodule Patterns.QueryShaping.Q006QueryMemberShapePreset do
  @moduledoc """
  A join that the domain declares as a query member.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :customer_id, :order_number, :status],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        customer_id: %{type: :integer},
        order_number: %{type: :string},
        status: %{type: :string}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for query members, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)
    {:ok, customers} = Session.engine(session, customers(orders))

    customers
    |> Selecto.with_subquery(:processing_orders)
    |> Selecto.select(["name", "tier", "processing_orders.order_number"])
    |> Selecto.order_by({"name", :asc})
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end

  # The member's query reads another domain, so the domain is built around it.
  defp customers(orders) do
    %{
      name: "Customers",
      source: %{
        source_table: "customers",
        primary_key: :id,
        fields: [:id, :name, :tier],
        redact_fields: [],
        columns: %{id: %{type: :integer}, name: %{type: :string}, tier: %{type: :string}},
        associations: %{}
      },
      schemas: %{},
      joins: %{},
      query_members: %{
        subqueries: %{
          processing_orders: %{
            query: fn _customers ->
              orders
              |> Selecto.select(["customer_id", "order_number"])
              |> Selecto.filter({"status", "processing"})
            end,
            type: :left,
            on: [%{left: "id", right: "customer_id"}]
          }
        }
      }
    }
  end
end
