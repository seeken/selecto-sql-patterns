defmodule SelectoPatterns.MixProject do
  use Mix.Project

  def project do
    [
      app: :selecto_patterns,
      version: "0.1.0",
      elixir: "~> 1.18",
      deps: deps(),
      aliases: aliases(),
      description: "The Selecto SQL patterns written with Selecto.Repo and Selecto"
    ]
  end

  def cli do
    [preferred_envs: [precommit: :test]]
  end

  def application do
    [extra_applications: [:logger]]
  end

  defp deps do
    [
      ecosystem_dep(:selecto, "selecto",
        ref: "448a59ac0c736b1a62586c8ac29e474021bd4e28",
        override: true
      ),
      ecosystem_dep(:selecto_repo, "selecto_repo",
        ref: "7bbc6a35307a215f0dc439621c0f7a3af8aede53"
      ),
      ecosystem_dep(:selecto_db_postgresql, "selecto_db_postgresql",
        ref: "063e7ff2874a9d2ef647c9074fa27ad562bf5e77",
        override: true
      ),
      ecosystem_dep(:selecto_db_sqlite, "selecto_db_sqlite",
        ref: "8e1c59fcd10abaf8cf27df7b956187012257bef4",
        override: true
      ),
      ecosystem_dep(:selecto_db_mysql, "selecto_db_mysql",
        ref: "ed00f6fa4e8b15e2a5cf814970138bbabbc08128"
      ),
      ecosystem_dep(:selecto_db_mariadb, "selecto_db_mariadb",
        ref: "e089112230ed9ced3a689c1eab9bdce16fe7d160"
      ),
      ecosystem_dep(:selecto_db_duckdb, "selecto_db_duckdb",
        ref: "c70a99bb217824acff423306e628b2b1c19144fd"
      ),
      {:jason, "~> 1.4"}
    ]
  end

  defp aliases do
    [
      "patterns.publish": [
        "patterns.run",
        "cmd python3 conformance/publish.py tmp/results.json",
        "cmd python3 scripts/update_pages.py"
      ],
      precommit: ["compile --warnings-as-errors", "format --check-formatted", "test"]
    ]
  end

  # --- Selecto ecosystem dependency resolution -------------------------------
  # Resolves a sibling Selecto package from a local checkout when one is
  # available and from its pinned GitHub commit otherwise.
  #
  #   SELECTO_LIVE_<SIBLING>       path to a checkout, overriding discovery
  #   SELECTO_ECOSYSTEM_USE_LOCAL  1/true forces siblings, 0/false forces git
  #   SELECTO_ECOSYSTEM_GIT_URL    "ssh" fetches over SSH instead of HTTPS
  #
  # This is the block every Selecto repo carries, except that siblings are two
  # directories up: this project is a folder of its repository.
  defp ecosystem_dep(name, sibling_name, opts) do
    {ref, dep_opts} = Keyword.pop!(opts, :ref)

    case ecosystem_sibling_path(sibling_name) do
      nil -> {name, Keyword.merge(ecosystem_git_source(sibling_name, ref), dep_opts)}
      path -> {name, Keyword.put(dep_opts, :path, path)}
    end
  end

  defp ecosystem_git_source(sibling_name, ref) do
    case System.get_env("SELECTO_ECOSYSTEM_GIT_URL") do
      value when value in ["ssh", "SSH"] ->
        [git: "git@github.com:seeken/#{sibling_name}.git", ref: ref]

      _value ->
        [github: "seeken/#{sibling_name}", ref: ref]
    end
  end

  defp ecosystem_sibling_path(sibling_name) do
    case System.get_env("SELECTO_LIVE_" <> String.upcase(sibling_name)) do
      path when is_binary(path) and path != "" ->
        Path.expand(path, __DIR__)

      _value ->
        sibling = Path.expand("../../#{sibling_name}", __DIR__)

        case System.get_env("SELECTO_ECOSYSTEM_USE_LOCAL") do
          value when value in ["0", "false", "FALSE", "no", "NO", "off", "OFF"] -> nil
          value when value in ["1", "true", "TRUE", "yes", "YES", "on", "ON"] -> sibling
          _value -> if File.dir?(sibling), do: sibling
        end
    end
  end
end
