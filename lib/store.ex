defmodule Cythe.Store do
  use GenServer

  def start_link(values), do: GenServer.start_link(__MODULE__, values, name: __MODULE__)
  def init(values), do: {:ok, values}

  def get_repos(), do: GenServer.call(__MODULE__, :get_repos)

  def handle_call(:get_repos, _, state) do
    {:reply, state, state}
  end
end
