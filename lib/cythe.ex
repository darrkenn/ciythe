defmodule Cythe.System do
  use Application

  def start(_type, _args) do
    IO.puts("Starting cythe")

    children = [{Bandit, plug: Cythe.Web}]
    opts = [strategy: :one_for_one, name: Cythe.Supervisor]
    Supervisor.start_link(children, opts)
  end

end
