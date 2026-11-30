defmodule Cythe.System do
  use Application

  def start(_type, _args) do
    config = Cythe.Properties.load_config()
    repos = Cythe.Properties.load_repos()
    secrets = Cythe.Properties.load_secrets(repos)
    workers = Cythe.Properties.load_workers()

    children = [
      {Bandit, plug: Cythe.Web, scheme: :http, port: Map.get(config, "port")},
      {Cythe.Store, {repos, secrets, workers}}
    ]

    opts = [strategy: :one_for_one, name: Cythe.Supervisor]
    Supervisor.start_link(children, opts)
  end
end
