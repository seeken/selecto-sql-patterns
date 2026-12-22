defmodule Patterns.SetOperations.So008UnionWithColumnMapping do
  @moduledoc """
  Customers and vendor contacts in one list, although their columns have other names.
  """

  use Selecto.Repo.Registry

  alias Selecto.Repo.Session

  domain :customers, %{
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
    joins: %{}
  }

  domain :vendor_contacts, %{
    name: "Vendor contacts",
    source: %{
      source_table: "vendor_contacts",
      primary_key: :id,
      fields: [:id, :company_name, :segment],
      redact_fields: [],
      columns: %{id: %{type: :integer}, company_name: %{type: :string}, segment: %{type: :string}},
      associations: %{}
    },
    schemas: %{},
    joins: %{}
  }

  # Selecto.Repo has no builder for set operations, so this uses the session's engine.
  def query(session) do
    {:ok, customers} = Session.engine(session, :customers)
    {:ok, vendor_contacts} = Session.engine(session, :vendor_contacts)

    customers = Selecto.select(customers, ["name", "tier"])
    vendor_contacts = Selecto.select(vendor_contacts, ["company_name", "segment"])

    Selecto.union(customers, vendor_contacts,
      column_mapping: [{"name", "company_name"}, {"tier", "segment"}]
    )
  end

  def run(adapter, connection) do
    [registry: __MODULE__, adapter: adapter, connection: connection, unscoped: true]
    |> Session.new!()
    |> query()
    |> Selecto.execute()
  end
end
