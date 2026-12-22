defmodule PatternsTest do
  use ExUnit.Case, async: false

  alias Patterns.Conformance.{Databases, Examples}

  @examples Examples.all()

  test "there is one example for each pattern" do
    expected = "conformance/expected.json" |> File.read!() |> Jason.decode!()
    ids = Map.keys(expected["patterns"]) ++ Map.keys(expected["excluded"])
    assert Enum.sort(ids) == Enum.map(@examples, &elem(&1, 0))
  end

  test "an example names no module but itself and those of Selecto" do
    for {id, path, module} <- @examples do
      {_ast, names} =
        path
        |> File.read!()
        |> Code.string_to_quoted!()
        |> Macro.prewalk([], fn
          {:__aliases__, _, parts} = node, names -> {node, [Module.concat(parts) | names]}
          node, names -> {node, names}
        end)

      # The short names are those the aliases of the file introduce.
      allowed = [module, Selecto, CTE, Expr, Repo, Session]

      foreign =
        for name <- Enum.uniq(names),
            name not in allowed,
            not String.starts_with?(inspect(name), "Selecto."),
            do: name

      assert foreign == [], "#{id} names #{inspect(foreign)}"
    end
  end

  test "an example never builds an engine of its own" do
    for {id, path, _module} <- @examples do
      source = File.read!(path)
      refute source =~ "configure", id
      assert source =~ "Session.new!", id
    end
  end

  test "an example that uses the engine says why, and only such an example does" do
    {adapter, connection, _version} = Databases.open!(:sqlite)

    for {id, path, module} <- @examples do
      via = Examples.via(id, module, Examples.session(module, adapter, connection))
      says = File.read!(path) =~ "Selecto.Repo has no builder for"
      assert says == (via == "engine"), id
    end
  end

  for database <- [:sqlite, :duckdb] do
    test "every example runs on #{database} or is refused for a missing feature" do
      {adapter, connection, _version} = Databases.open!(unquote(database))

      for {id, _path, module} <- @examples, not String.starts_with?(id, "G") do
        result = Examples.run(id, module, adapter, connection)
        assert result.status in ["ok", "refused"], "#{id}: #{inspect(result)}"
      end
    end
  end

  test "each example that runs sends one statement, and it is the one its query compiles to" do
    {adapter, connection, _version} = Databases.open!(:sqlite)

    for {id, _path, module} <- @examples, not String.starts_with?(id, "G") do
      query =
        apply(module, :query, [
          Examples.session(module, adapter, connection) | Examples.argument(id)
        ])

      with %Selecto{} <- query,
           %{status: "ok", sql: sql} <- Examples.run(id, module, adapter, connection) do
        assert plain(sql) == query |> Selecto.to_sql() |> elem(0) |> plain(), id
      end
    end
  end

  # Selecto numbers the aliases of its EXISTS subqueries anew for each query.
  defp plain(sql), do: String.replace(sql, ~r/selecto_rr_\d+/, "selecto_rr")
end
