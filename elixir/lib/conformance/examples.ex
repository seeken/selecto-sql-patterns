defmodule Patterns.Conformance.Examples do
  @moduledoc """
  The example modules under `lib/patterns`, and how the runner reads their rows.
  """

  alias Patterns.Conformance.Observed
  alias Selecto.Repo

  # The value each example with an argument is run with.
  @arguments %{
    "F008" => "platinum",
    "P002" => 1000,
    "P003" => 5000,
    "P005" => ~N[2024-01-15 00:00:00],
    "P008" => {1000, 500},
    "S005" => "gold",
    "S006" => "gold",
    "T007" => {~N[2024-02-01 00:00:00], 2000}
  }

  @doc "`{id, path, module}` of every example, sorted by id."
  def all do
    "lib/patterns/*/*.ex"
    |> Path.wildcard()
    |> Enum.map(fn path ->
      [_all, name] = Regex.run(~r/^defmodule (\S+) do$/m, File.read!(path))
      [id | _slug] = path |> Path.basename(".ex") |> String.upcase() |> String.split("_")
      {id, path, Module.concat([name])}
    end)
    |> Enum.sort()
  end

  @doc "Whether an example asks `Selecto.Repo`'s query builder or the session's engine."
  def via(id, module, session) do
    case apply(module, :query, [session | argument(id)]) do
      %Repo.Query{} -> "repo"
      %Selecto{} -> "engine"
    end
  end

  # Selecto asks the database for its time zone before a query that may need it.
  @clock "SELECT current_setting('TimeZone'), CURRENT_DATE"

  @doc """
  Runs an example. It is `refused` when Selecto named a feature the database or
  its adapter lacks and sent no statement for the pattern, and `failed` on any
  other error.
  """
  def run(id, module, adapter, connection) do
    {result, statements} =
      Observed.observe(statement_functions(adapter), :global, fn ->
        try do
          apply(module, :run, [adapter, connection | argument(id)])
        rescue
          error -> {:error, error}
        end
      end)

    case {result, Enum.reject(statements, fn {sql, _params} -> sql == @clock end)} do
      {{:ok, found}, [{sql, params}]} ->
        query = apply(module, :query, [session(module, adapter, connection) | argument(id)])
        %{status: "ok", sql: sql, params: encode(params), rows: encode(rows(query, found))}

      {{:error, error}, sent} ->
        if sent == [] and unsupported?(error),
          do: %{status: "refused", reason: reason(error)},
          else: failed(error, List.last(sent))
    end
  end

  # Selecto calls `execute_query/4` of an adapter that has one.
  defp statement_functions(adapter) do
    if Code.ensure_loaded?(adapter) and function_exported?(adapter, :execute_query, 4),
      do: [{adapter, :execute_query}],
      else: [{adapter, :execute}]
  end

  defp failed(error, nil), do: %{status: "failed", reason: reason(error), sql: "", params: []}

  defp failed(error, {sql, params}),
    do: %{status: "failed", reason: reason(error), sql: sql, params: encode(params)}

  defp unsupported?(error),
    do: feature(error) != nil or Exception.message(error) =~ "does not support"

  defp reason(error) do
    case feature(error) do
      nil -> "#{Exception.message(error)}#{code(error)}"
      feature -> "#{Exception.message(error)} (#{feature})"
    end
  end

  defp code(%{code: code}) when not is_nil(code), do: " (#{code})"
  defp code(_error), do: ""

  defp feature(%{details: %{unsupported_feature: feature}}), do: feature
  defp feature(%{details: %{reason: :lateral_unsupported = reason}}), do: reason
  defp feature(_error), do: nil

  def session(module, adapter, connection) do
    Repo.Session.new!(
      registry: module,
      adapter: adapter,
      connection: connection,
      unscoped: true
    )
  end

  def argument(id), do: @arguments |> Map.take([id]) |> Map.values()

  # The repository returns maps. A row of the pattern is the selected names in
  # the order they were selected; the primary key the maps also hold is not one.
  defp rows(%Repo.Query{selected: selected}, found) do
    paths = Enum.map(selected, &path/1)
    for row <- found, do: Enum.map(paths, &fetch!(row, &1))
  end

  defp rows(%Selecto{}, {rows, _columns, _aliases}), do: Enum.map(rows, &to_list/1)

  defp path(name) when is_binary(name), do: String.split(name, ".")
  defp path({:field, _expression, name}), do: [to_string(name)]

  defp fetch!(nil, [_name | _rest]), do: nil
  defp fetch!(value, []), do: value
  defp fetch!(row, [name | rest]), do: row |> Map.fetch!(name) |> fetch!(rest)

  defp to_list(row) when is_tuple(row), do: Tuple.to_list(row)
  defp to_list(row), do: row

  @doc "A value as the comparison reads it: decimals and times are text."
  def encode(%Decimal{} = value), do: Decimal.to_string(value, :normal)

  def encode(%struct{} = value) when struct in [Date, Time, NaiveDateTime, DateTime],
    do: struct.to_iso8601(value)

  # The DuckDB driver returns a timestamp as Erlang writes one.
  def encode({{_year, _month, _day} = date, {hour, minute, second, microsecond}}) do
    date
    |> Date.from_erl!()
    |> NaiveDateTime.new!(Time.new!(hour, minute, second, microsecond))
    |> NaiveDateTime.to_iso8601()
  end

  def encode(%{} = value) when not is_struct(value),
    do: Map.new(value, fn {key, item} -> {to_string(key), encode(item)} end)

  def encode(value) when is_list(value), do: Enum.map(value, &encode/1)

  def encode(value)
      when is_number(value) or is_binary(value) or is_boolean(value) or is_nil(value),
      do: value
end
