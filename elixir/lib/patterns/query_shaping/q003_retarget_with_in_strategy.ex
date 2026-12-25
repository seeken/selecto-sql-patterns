defmodule Patterns.QueryShaping.Q003RetargetWithInStrategy do
  @moduledoc """
  The orders of one event's attendees, chosen by an IN subquery.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :events, %{
    name: "Events",
    source: %{
      source_table: "events",
      primary_key: :event_id,
      fields: [:event_id],
      redact_fields: [],
      columns: %{event_id: %{type: :integer}},
      associations: %{
        attendees: %{
          queryable: :attendees,
          field: :attendees,
          owner_key: :event_id,
          related_key: :event_id
        }
      }
    },
    schemas: %{
      attendees: %{
        source_table: "attendees",
        primary_key: :attendee_id,
        fields: [:attendee_id, :event_id],
        redact_fields: [],
        columns: %{attendee_id: %{type: :integer}, event_id: %{type: :integer}},
        associations: %{
          orders: %{
            queryable: :orders,
            field: :orders,
            owner_key: :attendee_id,
            related_key: :attendee_id
          }
        }
      },
      orders: %{
        source_table: "orders",
        primary_key: :order_id,
        fields: [:order_id, :attendee_id, :product_name, :quantity],
        redact_fields: [],
        columns: %{
          order_id: %{type: :integer},
          attendee_id: %{type: :integer},
          product_name: %{type: :string},
          quantity: %{type: :integer}
        },
        associations: %{}
      }
    },
    joins: %{
      attendees: %{
        type: :left,
        name: "attendees",
        joins: %{orders: %{type: :left, name: "orders"}}
      }
    }
  }

  # Selecto.Repo has no builder for retargeting, so this uses the session's engine.
  def query(session) do
    {:ok, events} = Session.engine(session, :events)

    events
    |> Selecto.filter({"event_id", 2000})
    |> Selecto.retarget("attendees.orders", strategy: :in)
    |> Selecto.select(["product_name", "quantity"])
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
