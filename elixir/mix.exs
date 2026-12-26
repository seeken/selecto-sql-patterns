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
        ref: "3db4ce5cd8cb4325aceb6748b19f2dca5cd83b10",
        override: true
      ),
      ecosystem_dep(:selecto_repo, "selecto_repo",
        ref: "d5e322a5c99cc71cdd34817299e8fdb30f83ce11"
      ),
      ecosystem_dep(:selecto_db_postgresql, "selecto_db_postgresql",
        ref: "38022dd9bc7f866019541963fa9c958d27d2b91e",
        override: true
      ),
      ecosystem_dep(:selecto_db_sqlite, "selecto_db_sqlite",
        ref: "442d9e49f2662c2560934f1c8e7fc064f59039f6",
        override: true
      ),
      ecosystem_dep(:selecto_db_mysql, "selecto_db_mysql",
        ref: "9104958f9f79b64c4a4894c7cb183e4c2013f3e6"
      ),
      ecosystem_dep(:selecto_db_mariadb, "selecto_db_mariadb",
        ref: "858544ffc0375356bb7ff7f6f690d5311b83406a"
      ),
      ecosystem_dep(:selecto_db_duckdb, "selecto_db_duckdb",
        ref: "59d78e3e86d52192a0db67f8eae62b52afd0d55b"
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
