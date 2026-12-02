defmodule Cythe.Properties do
  @default_port 8091
  @default_log_level "error"
  @default_config %{
    "port" => @default_port,
    "log_level" => @default_log_level
  }

  @log_levels ["none", "error", "info"]

  @spec load_config() :: {atom(), String.t()}
  def load_config() do
    case File.read("/var/cythe/controller/config.json") do
      {:ok, contents} ->
        case Jason.decode(contents) do
          {:ok, config} ->
            validate_config(config)

          {:error, _} ->
            :logger.error("cythe: invalid json:\n#{contents}")
            @default_config
        end

      {:error, _} ->
        @default_config
    end
  end

  @spec load_repos() :: list()
  def load_repos() do
    case File.read("/var/cythe/controller/repos.json") do
      {:ok, contents} ->
        if String.length(contents) == 0 do
          :logger.error("cythe: /var/cythe/controller/repos.json is empty")
          exit(1)
        else
          case Jason.decode(contents) do
            {:ok, repos} ->
              validate_repos(repos)
              repos

            {:error, _} ->
              :logger.error("cythe: invalid json:\n#{contents}")
              exit(1)
          end
        end

      {:error, _} ->
        :logger.error("cythe: /var/cythe/controller/repos.json doesn't exist")
        exit(1)

        []
    end
  end

  @spec load_secrets(list()) :: map()
  def load_secrets(repos) do
    paths = Path.wildcard("/var/cythe/controller/secrets/*.json")

    secrets =
      List.foldl(paths, %{}, fn s, acc ->
        key =
          String.replace_prefix(s, "/var/cythe/controller/secrets/", "")
          |> String.replace_suffix(".json", "")

        contents =
          case File.read(s) do
            {:ok, contents} ->
              case Jason.decode(contents) do
                {:ok, secrets} ->
                  secrets

                {:error, _} ->
                  :logger.error("cythe: invalid json[#{s}]:\n#{contents}")
                  exit(1)
              end

            {:error, _} ->
              []
          end

        Map.put(
          acc,
          key,
          contents
        )
      end)

    if secrets == %{} do
      :logger.error("cythe: there are no secrets")
      exit(1)
    end

    validate_secrets(secrets, repos)
    secrets
  end

  @spec load_workers() :: list()
  def load_workers() do
    paths = Path.wildcard("/var/cythe/controller/workers/*.json")

    workers =
      List.foldl(paths, [], fn p, acc ->
        contents =
          case File.read(p) do
            {:ok, contents} ->
              case Jason.decode(contents) do
                {:ok, workers} ->
                  workers

                {:error, _} ->
                  :logger.error("cythe: invalid json[#{p}]:\n#{contents}")
                  exit(1)
              end

            {:error, _} ->
              []
          end

        [contents | acc]
      end)

    validate_workers(workers)

    workers
  end

  @spec validate_workers(list()) :: {}
  defp validate_workers(workers) do
    validate = fn worker ->
      check = fn v -> v == nil || v == "" end

      check_ip = fn ip ->
        ip == nil ||
          !is_list(ip) ||
          length(ip) != 4 ||
          List.foldl(ip, false, fn octet, acc ->
            if acc do
              true
            else
              if !is_number(octet) do
                true
              else
                false
              end
            end
          end)
      end

      ip = Map.get(worker, "ip")
      name = Map.get(worker, "name")
      port = Map.get(worker, "port")
      secret = Map.get(worker, "secret")

      if check.(name) do
        :logger.error("cythe: invalid worker name}")
        exit(1)
      end

      if check.(secret) do
        :logger.error("cythe: invalid secret")
        exit(1)
      end

      if port == nil || port == 0 do
        :logger.error("cythe: invalid port")
        exit(1)
      end

      if check_ip.(ip) do
        :logger.error("cythe: invalid ip")
        exit(1)
      end
    end

    for worker <- workers, do: validate.(worker)
  end

  @spec validate_secrets(map(), list()) :: {}
  defp validate_secrets(secrets, repos) do
    validate = fn repo ->
      org = Map.get(repo, "org")
      name = Map.get(repo, "name")

      org_secrets = Map.get(secrets, org)

      if org_secrets == nil || org_secrets == %{} do
        :logger.error("cythe: no secrets for org: #{org}")
        exit(1)
      end

      secret = Map.get(org_secrets, name)

      if secrets == nil || secret == "" do
        :logger.error("cythe: invalid secret for: #{org}/#{name}")
        exit(1)
      end
    end

    for repo <- repos, do: validate.(repo)
  end

  @spec validate_repos(list()) :: {}
  defp validate_repos(repos) do
    validate = fn repo ->
      validate_field = fn field, repo ->
        is_valid_string = fn string ->
          try do
            if String.length(string) == 0 do
              :logger.error(
                "cythe: /var/cythe/controller/repos.json: field \"#{field}\" is empty"
              )

              exit(1)
            end
          rescue
            _ ->
              :logger.error(
                "cythe: /var/cythe/controller/repos.json: field \"#{string}\" invalid data-type"
              )

              exit(1)
          end
        end

        is_valid_string.(Map.get(repo, field))
      end

      {res, field} =
        cond do
          !Map.has_key?(repo, "name") -> {:error, "name"}
          !Map.has_key?(repo, "org") -> {:error, "org"}
          !Map.has_key?(repo, "url") -> {:error, "url"}
          true -> {:ok, ""}
        end

      if res != :ok do
        :logger.error("cythe: /var/cythe/controller/repos.json: field \"#{field}\" missing")
        exit(1)
      end

      for f <- ["name", "org", "url"], do: validate_field.(f, repo)
    end

    for repo <- repos, do: validate.(repo)
  end

  @spec validate_config(map()) :: map()
  defp validate_config(config) do
    validate = fn map, key, def_val, vali_fun ->
      if !Map.has_key?(map, key) do
        Map.put(map, key, def_val)
      else
        val = Map.get(map, key)

        if vali_fun.(val) do
          Map.replace(map, key, def_val)
        else
          map
        end
      end
    end

    validate.(config, "port", @default_port, fn v ->
      v == nil || !is_number(v) || v < 0 || v > 65535
    end)
    |> validate.("log_level", @default_log_level, fn v -> !Enum.member?(@log_levels, v) end)
  end
end
