defmodule Patterns.Conformance.Observed do
  @moduledoc """
  Records the statements that are sent while a function runs.

  The functions that take a statement are traced, so the adapter that runs is the
  one an application would use. Every process is traced, because an adapter may
  send a statement from the process that owns the connection. Each function takes `(connection, sql, params, options)`.
  """

  @doc """
  Runs `fun` and returns `{result, [{sql, params}]}` with the statements that
  reached any of `functions`, a list of `{module, name}`, in order.

  `scope` is `:global` for the calls that come from other modules and `:local`
  for all calls.
  """
  def observe(functions, scope, fun) do
    collector = spawn_link(fn -> collect([]) end)

    for {module, name} <- functions do
      Code.ensure_loaded!(module)
      :erlang.trace_pattern({module, name, 4}, true, [scope])
    end

    :erlang.trace(:all, true, [:call, {:tracer, collector}])

    try do
      result = fun.()
      :erlang.trace(:all, false, [:call])
      delivered = :erlang.trace_delivered(:all)
      receive do: ({:trace_delivered, :all, ^delivered} -> :ok)
      send(collector, {:statements, self()})
      receive do: ({:statements, statements} -> {result, statements})
    after
      :erlang.trace(:all, false, [:call])

      for {module, name} <- functions,
          do: :erlang.trace_pattern({module, name, 4}, false, [scope])
    end
  end

  defp collect(statements) do
    receive do
      {:trace, _pid, :call, {_module, _name, [_connection, sql, params, _options]}} ->
        collect([{IO.iodata_to_binary(sql), params || []} | statements])

      {:statements, caller} ->
        send(caller, {:statements, Enum.reverse(statements)})
    end
  end
end
