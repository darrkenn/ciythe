defmodule Cythe.Web do
  use Plug.Router

  plug(:match)
  plug(:dispatch)

  # STATIC
  get "/static/homepage.js" do
    data =
      case File.read("static/js/homepage.js") do
        {:ok, contents} -> contents
        {:error, _} -> ""
      end

    send_resp(conn, 200, data)
  end

  get "/" do
    data =
      case File.read("static/pages/index.html") do
        {:ok, contents} -> contents
        {:error, _} -> "cant load page"
      end

    send_resp(conn, 200, data)
  end

  # API
  get "/api/orgs" do
    orgs =
      try do
        Jason.encode!(Cythe.Store.get_orgs())
      rescue
        _ ->
          ""
      end

    send_resp(conn, 200, orgs)
  end

  get "/api/repolist" do
    repos =
      try do
        Jason.encode!(Cythe.Store.get_repo_list())
      rescue
        _ -> ""
      end

    send_resp(conn, 200, repos)
  end

  match _ do
    send_resp(conn, 404, "Not found")
  end
end
