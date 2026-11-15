defmodule Cythe.Store do
  use GenServer

  def start_link(repos), do: GenServer.start_link(__MODULE__, repos, name: __MODULE__)
  def init({repos, secrets}), do: {:ok, {repos, secrets}}

  def get_repo_list(), do: GenServer.call(__MODULE__, :get_repo_list)
  def get_orgs(), do: GenServer.call(__MODULE__, :get_orgs)
  def get_repo(repo), do: GenServer.call(__MODULE__, {:get_repo, repo})

  def get_secret(org, name), do: GenServer.call(__MODULE__, {:get_secret, {org, name}})

  def handle_call(:get_repo_list, _, {repos, secrets}) do
    {:reply, List.foldr(repos, [], fn r, acc -> [Map.get(r, "name") | acc] end), {repos, secrets}}
  end

  def handle_call(:get_orgs, _, {repos, secrets}) do
    {:reply,
     List.foldr(repos, [], fn r, acc ->
       org = Map.get(r, "org")

       if !Enum.member?(acc, org) do
         [org | acc]
       else
         acc
       end
     end), {repos, secrets}}
  end

  def handle_call({:get_repo, repo}, _, {repos, secrets}) do
    {:reply, Enum.find(repos, nil, fn r -> Map.get(r, "name") == repo end), {repos, secrets}}
  end

  def handle_call({:get_secret, {org, name}}, _, {repos, secrets}) do
    org_secrets = Map.get(secrets, org)

    secret =
      if org_secrets == nil do
        nil
      else
        Map.get(org_secrets, name)
      end

    {:reply, secret, {repos, secrets}}
  end
end
