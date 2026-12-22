defmodule Patterns.TimeSeries.T008TimestampBasedSetMerge do
  @moduledoc """
  The 50 newest rows over current and archived orders together.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "orders",
      primary_key: :id,
      fields: [:id, :order_number, :inserted_at, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        inserted_at: %{type: :naive_datetime},
        total: %{type: :decimal}
      },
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
      fields: [:id, :order_number, :inserted_at, :total],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        order_number: %{type: :string},
        inserted_at: %{type: :naive_datetime},
        total: %{type: :decimal}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for set operations, so this uses the session's engine.
  def query(session) do
    {:ok, orders} = Session.engine(session, :orders)
    {:ok, archived_orders} = Session.engine(session, :archived_orders)

    orders = Selecto.select(orders, ["order_number", "inserted_at", "total"])
    archived_orders = Selecto.select(archived_orders, ["order_number", "inserted_at", "total"])

    orders
    |> Selecto.union(archived_orders, all: true)
    |> Selecto.order_by({"inserted_at", :desc})
    |> Selecto.limit(50)
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
