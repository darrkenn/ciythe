defmodule Cythe.Store do
  use GenServer

  def start_link(repos), do: GenServer.start_link(__MODULE__, repos, name: __MODULE__)
  def init(repos), do: {:ok, repos}

  def get_repo_list(), do: GenServer.call(__MODULE__, :get_repo_list)
  def get_orgs(), do: GenServer.call(__MODULE__, :get_orgs)

  def get_repo(repo), do: GenServer.call(__MODULE__, {:get_repo, repo})

  def handle_call(:get_repo_list, _, repos) do
    {:reply, List.foldr(repos, [], fn r, acc -> [Map.get(r, "name") | acc] end), repos}
  end

  def handle_call(:get_orgs, _, repos) do
    {:reply,
     List.foldr(repos, [], fn r, acc ->
       org = Map.get(r, "org")

       if !Enum.member?(acc, org) do
         [org | acc]
       else
         acc
       end
     end), repos}
  end

  def handle_call({:get_repo, repo}, _, repos) do
    {:reply, Enum.find(repos, nil, fn r -> Map.get(r, "name") == repo end), repos}
  end
end
