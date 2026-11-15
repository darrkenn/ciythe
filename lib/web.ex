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
  post "/api/hook" do
    validate_json = fn json ->
      if json == nil do
        true
      else
        cond do
          !Map.has_key?(json, "name") -> true
          !Map.has_key?(json, "org") -> true
          !Map.has_key?(json, "branch") -> true
          !Map.has_key?(json, "commit") -> true
          true -> false
        end
      end
    end

    signature_header = Plug.Conn.get_req_header(conn, "x-cythe-signature")

    if signature_header == [] do
      send_resp(conn, 400, "signature-not-present")
    else
      remote_signature = List.first(signature_header)

      body =
        case read_body(conn) do
          {:ok, body, _} -> body
          _ -> nil
        end

      if body == nil do
        send_resp(conn, 400, "no-body")
      else
        json =
          case Jason.decode(body) do
            {:ok, json} -> json
            {:error, _} -> nil
          end

        if validate_json.(json) do
          send_resp(conn, 400, "bad-json")
        else
          org = Map.get(json, "org")
          name = Map.get(json, "name")

          secret = Cythe.Store.get_secret(org, name)

          signature =
            String.downcase(:binary.encode_hex(:crypto.hash(:sha512, "#{body}#{secret}")))

          if signature != remote_signature do
            send_resp(conn, 400, "invalid-signature")
          else
            send_resp(conn, 200, "")
          end
        end
      end
    end
  end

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
