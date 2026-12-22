defmodule Mix.Tasks.Patterns.Run do
  @shortdoc "Runs every example and writes tmp/results.json"

  @moduledoc """
  Runs every example on each database and writes `tmp/results.json` for
  `conformance/compare.py` and `conformance/publish.py`.

      mix patterns.run
      mix patterns.run --only postgresql,sqlite

  The geospatial examples need PostGIS. They are compiled and not run.
  """

  use Mix.Task

  alias Patterns.Conformance.{Databases, Examples}

  @requirements ["app.start"]

  @impl true
  def run(args) do
    {options, []} = OptionParser.parse!(args, strict: [only: :string])
    names = names(options[:only])

    examples = Examples.all()
    {spatial, relational} = Enum.split_with(examples, fn {id, _, _} -> spatial?(id) end)
    opened = for name <- names, do: {name, Databases.open!(name)}

    results = %{
      language: "elixir",
      label: "Elixir",
      fence: "elixir",
      package: "selecto_repo",
      engines: Map.new(opened, fn {name, {_, _, version}} -> {name, version} end),
      examples: Map.new(examples, fn {id, path, _} -> {id, path} end),
      via: via(examples, opened),
      companion: companion(spatial, opened),
      databases:
        Map.new(opened, fn {name, {adapter, connection, _}} ->
          {name,
           Map.new(relational, fn {id, _, module} ->
             {id, Examples.run(id, module, adapter, connection)}
           end)}
        end)
    }

    File.mkdir_p!("tmp")
    File.write!("tmp/results.json", Jason.encode!(results))
    Mix.shell().info("#{length(examples)} examples, #{length(opened)} databases")
  end

  defp names(nil), do: Databases.names()

  defp names(only) do
    wanted = String.split(only, ",")
    found = Enum.filter(Databases.names(), &(to_string(&1) in wanted))
    if length(found) != length(wanted), do: Mix.raise("unknown database in #{inspect(only)}")
    found
  end

  defp spatial?(id), do: String.starts_with?(id, "G")

  defp via(examples, [{_, {adapter, connection, _}} | _]) do
    Map.new(examples, fn {id, _, module} ->
      {id, Examples.via(id, module, Examples.session(module, adapter, connection))}
    end)
  end

  defp companion(spatial, opened) do
    case opened[:postgresql] do
      nil ->
        %{}

      {adapter, connection, _} ->
        Map.new(spatial, fn {id, _, module} ->
          session = Examples.session(module, adapter, connection)
          {sql, params} = session |> module.query() |> Selecto.to_sql()
          {id, %{sql: sql, params: Examples.encode(params)}}
        end)
    end
  end
end
