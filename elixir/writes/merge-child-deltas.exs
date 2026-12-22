defmodule Patterns.Writes.MergeChildDeltas do
  @moduledoc """
  Change an order and its items in one update: set the status, add an item,
  change one and delete one. All of it commits, or none of it.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo
  alias Selecto.Repo.Session

  @tenant %{tenant: %{field: :tenant_id, required: true, satisfied_by: [:trusted_context]}}

  domain :orders, %{
    name: "Orders",
    source: %{
      source_table: "atlas_merge_orders",
      primary_key: :id,
      tenant_field: :tenant_id,
      fields: [:id, :tenant_id, :status],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        tenant_id: %{type: :integer},
        status: %{type: :string}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{},
    writes: %{
      operations: %{update: %{enabled: true}},
      fields: %{status: %{updatable: true}},
      scope: @tenant,
      # Two edits of one version of an order conflict, instead of one being lost.
      row_revision: %{column: :status}
    }
  }

  domain :items, %{
    name: "Order items",
    source: %{
      source_table: "atlas_merge_order_items",
      primary_key: :id,
      tenant_field: :tenant_id,
      fields: [:id, :tenant_id, :order_id, :sku, :quantity],
      redact_fields: [],
      columns: %{
        id: %{type: :integer},
        tenant_id: %{type: :integer},
        order_id: %{type: :integer},
        sku: %{type: :string},
        quantity: %{type: :integer}
      },
      associations: %{}
    },
    schemas: %{},
    joins: %{},
    writes: %{
      operations: %{
        insert: %{enabled: true},
        update: %{enabled: true},
        delete: %{enabled: true}
      },
      fields: %{
        tenant_id: %{insertable: true, immutable: true, required_on: [:insert]},
        order_id: %{insertable: true, updatable: false},
        sku: %{insertable: true, updatable: true},
        quantity: %{insertable: true, updatable: true}
      },
      scope: @tenant
    }
  }

  owned :orders, :items,
    domain: :items,
    keys: [id: :order_id],
    ops: [:insert, :update, :delete],
    modes: [:delta]

  def run(adapter, connection) do
    session =
      Session.new!(registry: __MODULE__, adapter: adapter, connection: connection, tenant: 7)

    with {:ok, order} <-
           session
           |> Repo.from(:orders)
           |> Repo.select(["id", "status", "items.id", "items.sku", "items.quantity"])
           |> Repo.as_cone(1) do
      Repo.update_cone(
        order,
        %{
          status: "shipped",
          items: %{
            create: [%{sku: "D", quantity: 4}],
            update: [%{id: 1, quantity: 5}],
            delete: [%{id: 2}]
          }
        },
        session: session
      )
    end
  end
end
