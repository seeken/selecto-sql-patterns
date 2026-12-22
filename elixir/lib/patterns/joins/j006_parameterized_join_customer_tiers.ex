defmodule Patterns.Joins.J006ParameterizedJoinCustomerTiers do
  @moduledoc """
  Each order with its customer's name in a premium or a standard column.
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
        premium_customer: %{
          queryable: :customers,
          field: :premium_customer,
          owner_key: :customer_id,
          related_key: :id,
          where: %{tier: "premium"}
        },
        standard_customer: %{
          queryable: :customers,
          field: :standard_customer,
          owner_key: :customer_id,
          related_key: :id,
          where: %{tier: "standard"}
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
      premium_customer: %{type: :left, name: "premium_customer"},
      standard_customer: %{type: :left, name: "standard_customer"}
    }
  }

  def query(session) do
    session
    |> Repo.from(:orders)
    |> Repo.select([
      "order_number",
      Expr.as("premium_customer.name", "premium_name"),
      Expr.as("standard_customer.name", "standard_name")
    ])
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Repo.rows()
  end
end
