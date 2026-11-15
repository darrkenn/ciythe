defmodule Cythe.System do
  use Application

  def start(_type, _args) do
    IO.puts("Starting cythe")
    config = Cythe.Properties.load_config()
    repos = Cythe.Properties.load_repos()
    secrets = Cythe.Properties.load_secrets(repos)

    children = [
      {Bandit, plug: Cythe.Web, scheme: :http, port: Map.get(config, "port")},
      {Cythe.Store, {repos, secrets}}
    ]

    opts = [strategy: :one_for_one, name: Cythe.Supervisor]
    ret = Supervisor.start_link(children, opts)
    IO.inspect(Cythe.Store.get_secret("darrkenn", "cythe"))
    ret
  end
end
