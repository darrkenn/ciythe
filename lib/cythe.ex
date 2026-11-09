defmodule Cythe.System do
  use Application

  def start(_type, _args) do
    IO.puts("Starting cythe")
    config = Cythe.Properties.load_config()
    repos = Cythe.Properties.load_repos()
    IO.inspect(repos)

    children = [
      {Bandit, plug: Cythe.Web, scheme: :http, port: Map.get(config, "port")},
      {Cythe.Store, %{test: "hi"}}
    ]

    opts = [strategy: :one_for_one, name: Cythe.Supervisor]
    Supervisor.start_link(children, opts)
  end
end
