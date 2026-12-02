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

    construct_addr = fn ip, port ->
      "http://#{Enum.at(ip, 0)}.#{Enum.at(ip, 1)}.#{Enum.at(ip, 2)}.#{Enum.at(ip, 3)}:#{port}"
    end

    signature_header = Plug.Conn.get_req_header(conn, "x-cythe-signature")

    if signature_header == [] do
      :logger.warning("cythe: client didn't send signature")
      send_resp(conn, 400, "signature-not-present")
    else
      remote_signature = List.first(signature_header)

      body =
        case read_body(conn) do
          {:ok, body, _} -> body
          _ -> nil
        end

      if body == nil do
        :logger.warning("cythe: client sent an empty body")
        send_resp(conn, 400, "no-body")
      else
        json =
          case Jason.decode(body) do
            {:ok, json} -> json
            {:error, _} -> nil
          end

        if validate_json.(json) do
          :logger.warning("cythe: bad json from client")
          send_resp(conn, 400, "bad-json")
        else
          org = Map.get(json, "org")
          name = Map.get(json, "name")
          branch = Map.get(json, "branch")

          secret = Cythe.Store.get_secret(org, name)

          signature =
            String.downcase(:binary.encode_hex(:crypto.hash(:sha512, "#{body}#{secret}")))

          if signature != remote_signature do
            :logger.warning("cythe: invalid signature from client")
            send_resp(conn, 400, "invalid-signature")
          else
            worker =
              Enum.find(Cythe.Store.get_workers(), fn w ->
                ip = Map.get(w, "ip")
                port = Map.get(w, "port")

                addr = construct_addr.(ip, port)

                case HTTPoison.get("#{addr}/api/pipelines") do
                  {:ok, %HTTPoison.Response{status_code: 200, body: body}} ->
                    case Jason.decode(body) do
                      {:ok, array} ->
                        pipeline =
                          Enum.find(array, fn p ->
                            p_name = Map.get(p, "name")
                            p_repo_name = Map.get(p, "repo_name")
                            p_org = Map.get(p, "org")
                            p_branch = Map.get(p, "branch")

                            if p_repo_name == name || p_org == org || p_branch == branch do
                              :logger.info(
                                "cythe: found pipeline[#{p_name}] for [#{org}/#{name}:#{branch}] on #{addr}"
                              )

                              true
                            end
                          end)

                        if pipeline != nil do
                          true
                        else
                          false
                        end

                      # Enum.member?(array, name)

                      {:error, _} ->
                        false
                    end

                  {_, _} ->
                    :logger.warning("cythe: pipeline request to #{addr} failed")
                    false
                end
              end)

            if worker == nil do
              :logger.warning(
                "cythe: there are no workers/pipelines for [#{org}/#{name}:#{branch}] "
              )

              send_resp(conn, 200, "")
            else
              req_json = "{\"name\": \"#{name}\",\"org\": \"#{org}\", \"branch\": \"#{branch}\"}"

              request_signature =
                String.downcase(
                  :binary.encode_hex(
                    :crypto.hash(:sha512, "#{req_json}#{Map.get(worker, "secret")}")
                  )
                )

              addr = construct_addr.(Map.get(worker, "ip"), Map.get(worker, "port"))

              case HTTPoison.post(
                     "#{addr}/api/start",
                     req_json,
                     [
                       {"X-Cythe-Signature", request_signature}
                     ]
                   ) do
                {:ok, %HTTPoison.Response{status_code: 200}} ->
                  :logger.info("cythe: sent post request to worker[#{addr}]")
                  send_resp(conn, 200, "")

                {_, _} ->
                  :logger.error("cythe: start request to worker[#{addr}] failed")
                  send_resp(conn, 500, "")
              end
            end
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
