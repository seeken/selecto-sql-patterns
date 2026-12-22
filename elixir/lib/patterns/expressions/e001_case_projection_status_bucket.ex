defmodule Patterns.Expressions.E001CaseProjectionStatusBucket do
  @moduledoc """
  Each order with a readable label for its status.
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
      fields: [:id, :order_number, :status],
      redact_fields: [],
      columns: %{id: %{type: :integer}, order_number: %{type: :string}, status: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  def query(session) do
    bucket =
      Expr.case_when(
        [
          {{"status", "processing"}, "Open"},
          {{"status", "shipped"}, "In Transit"},
          {{"status", "delivered"}, "Closed"}
        ],
        "Other"
      )

    session
    |> Repo.from(:orders)
    |> Repo.select(["order_number", "status", Expr.as(bucket, "status_bucket")])
    |> Repo.order_by("order_number")
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Repo.rows()
  end
end
