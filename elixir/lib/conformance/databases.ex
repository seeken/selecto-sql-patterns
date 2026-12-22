defmodule Patterns.Conformance.Databases do
  @moduledoc """
  The five databases the examples run on. SQLite and DuckDB run in memory. The
  servers are named by `ATLAS_POSTGRESQL_URL`, `ATLAS_MYSQL_URL` and
  `ATLAS_MARIADB_URL`, and each must name a disposable database: seeding drops
  and recreates its tables.
  """

  @adapters [
    postgresql: {SelectoDBPostgreSQL.Adapter, "SHOW server_version"},
    sqlite: {SelectoDBSQLite.Adapter, "SELECT sqlite_version()"},
    mysql: {Selecto.DB.MySQL, "SELECT version()"},
    mariadb: {SelectoDBMariaDB.Adapter, "SELECT version()"},
    duckdb: {SelectoDBDuckDB.Adapter, "SELECT version()"}
  ]

  def names, do: Keyword.keys(@adapters)

  @doc "Connects to a database, fills it with the seed and returns `{adapter, connection, version}`."
  def open!(name) do
    {adapter, version_query} = Keyword.fetch!(@adapters, name)
    {:ok, connection} = adapter.connect(options(name))
    seed!(adapter, connection, name)
    {adapter, connection, version!(adapter, connection, version_query)}
  end

  def version!(adapter, connection, query) do
    {:ok, %{rows: [[version]]}} = adapter.execute(connection, query, [], [])
    version |> String.split([" ", "-"]) |> hd() |> String.trim_leading("v")
  end

  def options(name) when name in [:sqlite, :duckdb], do: [database: ":memory:"]

  def options(name) do
    variable = "ATLAS_#{String.upcase(to_string(name))}_URL"
    uri = variable |> System.fetch_env!() |> URI.parse()
    [username | password] = String.split(uri.userinfo || "", ":", parts: 2)

    [
      hostname: uri.host,
      port: uri.port,
      username: username,
      password: List.first(password),
      database: String.trim_leading(uri.path, "/"),
      pool_size: 1
    ]
  end

  # A text search on these two needs the index that an application would have.
  defp indexes(name) when name in [:mysql, :mariadb],
    do: ["CREATE FULLTEXT INDEX products_name_text ON products (name)"]

  defp indexes(_name), do: []

  defp seed!(adapter, connection, name) do
    Path.join([File.cwd!(), "conformance", "seed", "#{name}.sql"])
    |> File.read!()
    |> String.split(";\n", trim: true)
    |> Enum.reject(&(String.trim(&1) == ""))
    |> Enum.concat(indexes(name))
    |> Enum.each(fn statement ->
      case adapter.execute(connection, statement, [], []) do
        {:ok, _result} -> :ok
        {:error, error} -> raise "seed failed on #{name}: #{inspect(error)}\n#{statement}"
      end
    end)
  end
end
