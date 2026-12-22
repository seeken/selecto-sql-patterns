defmodule Patterns.QueryShaping.Q011NestedJsonSubselectTree do
  @moduledoc """
  Each attendee with their orders, and in each order its items.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :attendees, %{
    name: "Attendees",
    source: %{
      source_table: "attendees",
      primary_key: :attendee_id,
      fields: [:attendee_id, :name, :email],
      redact_fields: [],
      columns: %{attendee_id: %{type: :integer}, name: %{type: :string}, email: %{type: :string}},
      associations: %{
        orders: %{
          queryable: :orders,
          field: :orders,
          owner_key: :attendee_id,
          related_key: :attendee_id
        }
      }
    },
    schemas: %{
      orders: %{
        source_table: "orders",
        primary_key: :order_id,
        fields: [:order_id, :attendee_id, :product_name],
        redact_fields: [],
        columns: %{
          order_id: %{type: :integer},
          attendee_id: %{type: :integer},
          product_name: %{type: :string}
        },
        associations: %{
          order_items: %{
            queryable: :order_items,
            field: :order_items,
            owner_key: :order_id,
            related_key: :order_id
          }
        }
      },
      order_items: %{
        source_table: "order_items",
        primary_key: :id,
        fields: [:id, :order_id, :sku, :quantity],
        redact_fields: [],
        columns: %{
          id: %{type: :integer},
          order_id: %{type: :integer},
          sku: %{type: :string},
          quantity: %{type: :integer}
        },
        associations: %{}
      }
    },
    joins: %{orders: %{type: :left, name: "orders"}}
  }

  # Selecto.Repo has no builder for correlated subselects, so this uses the session's engine.
  def query(session) do
    {:ok, attendees} = Session.engine(session, :attendees)

    attendees
    |> Selecto.select(["name", "email"])
    |> Selecto.subselect([
      %{
        fields: ["product_name"],
        target_schema: :orders,
        format: :json_agg,
        alias: "orders",
        join_path: [:orders],
        nested: [
          %{
            key: "items",
            fields: ["sku", "quantity"],
            target_schema: :order_items,
            format: :json_agg,
            join_path: [:orders, :order_items]
          }
        ]
      }
    ])
    |> Selecto.order_by({"name", :asc})
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
