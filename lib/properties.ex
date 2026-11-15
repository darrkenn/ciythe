defmodule Cythe.Properties do
  @default_port 8091
  @default_max_active_runners 4
  @default_log_level "error"
  @default_config %{
    "port" => @default_port,
    "max_active_runners" => @default_max_active_runners,
    "log_level" => @default_log_level
  }

  @log_levels ["none", "error", "info"]

  @spec load_config() :: {atom(), String.t()}
  def load_config() do
    case File.read("/var/cythe/config.json") do
      {:ok, contents} ->
        case Jason.decode(contents) do
          {:ok, config} ->
            validate_config(config)

          {:error, _} ->
            IO.puts("cythe: invalid json:\n#{contents}")
            @default_config
        end

      {:error, _} ->
        @default_config
    end
  end

  @spec load_repos() :: list()
  def load_repos() do
    case File.read("/var/cythe/repos.json") do
      {:ok, contents} ->
        if String.length(contents) == 0 do
          IO.puts("cythe: /var/cythe/repos.json is empty")
          exit(1)
        else
          case Jason.decode(contents) do
            {:ok, repos} ->
              validate_repos(repos)
              repos

            {:error, _} ->
              IO.puts("cythe: invalid json:\n#{contents}")
              exit(1)
          end
        end

      {:error, _} ->
        []
    end
  end

  @spec load_secrets(list()) :: map()
  def load_secrets(repos) do
    paths = Path.wildcard("/var/cythe/secrets/*.json")

    secrets =
      List.foldl(paths, %{}, fn s, acc ->
        key =
          String.replace_prefix(s, "/var/cythe/secrets/", "")
          |> String.replace_suffix(".json", "")

        contents =
          case File.read(s) do
            {:ok, contents} ->
              case Jason.decode(contents) do
                {:ok, secrets} ->
                  secrets

                {:error, _} ->
                  IO.puts("cythe: invalid json:\n#{contents}")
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

    validate_secrets(secrets, repos)
    secrets
  end

  @spec validate_secrets(map(), list()) :: {}
  defp validate_secrets(secrets, repos) do
    validate = fn repo ->
      org = Map.get(repo, "org")
      name = Map.get(repo, "name")

      org_secrets = Map.get(secrets, org)

      if org_secrets == nil || org_secrets == %{} do
        IO.puts("cythe: no secrets for org: #{org}")
        exit(1)
      end

      secret = Map.get(org_secrets, name)

      if secrets == nil || secret == "" do
        IO.puts("cythe: invalid secret for: #{org}/#{name}")
        exit(1)
      end
    end

    for repo <- repos, do: validate.(repo)
  end

  @spec validate_repos(list()) :: {}
  defp validate_repos(repos) do
    validate = fn repo ->
      validate_field = fn field, repo ->
        is_valid_string = fn string, key, field, is_field, is_key, is_val ->
          try do
            if String.length(string) == 0 do
              cond do
                is_field ->
                  IO.puts("cythe: /var/cythe/repos.json: field \"#{field}\" is empty")

                is_key ->
                  IO.puts("cythe: /var/cythe/repos.json: empty key")

                is_val ->
                  IO.puts("cythe: /var/cythe/repos.json: key \"#{key}\" val is empty")
              end

              exit(1)
            end
          rescue
            _ ->
              cond do
                is_field ->
                  IO.puts("cythe: /var/cythe/repos.json: field \"#{string}\" invalid data-type")

                is_key ->
                  IO.puts("cythe: /var/cythe/repos.json: key \"#{string}\" invalid data-type")

                is_val ->
                  IO.puts(
                    "cythe: /var/cythe/repos.json: val \"#{string}\" for key \"#{key}\" invalid data-type"
                  )
              end

              exit(1)
          end
        end

        if field == "secrets" do
          secrets = Map.get(repo, field)

          if !is_map(secrets) do
            IO.puts("cythe: /var/cythe/repos.json: field \"#{field}\" invalid data-type")
            exit(1)
          end

          Enum.each(secrets, fn {k, v} ->
            is_valid_string.(k, "", "", false, true, false)
            is_valid_string.(v, k, "", false, false, true)
          end)
        else
          is_valid_string.(Map.get(repo, field), "", field, true, false, false)
        end
      end

      {res, field} =
        cond do
          !Map.has_key?(repo, "name") -> {:error, "name"}
          !Map.has_key?(repo, "org") -> {:error, "org"}
          !Map.has_key?(repo, "url") -> {:error, "url"}
          !Map.has_key?(repo, "secrets") -> {:error, "secrets"}
          true -> {:ok, ""}
        end

      if res != :ok do
        IO.puts("cythe: /var/cythe/repos.json: field \"#{field}\" missing")
        exit(1)
      end

      for f <- ["name", "org", "url", "secrets"], do: validate_field.(f, repo)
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
    |> validate.("max_active_runners", @default_max_active_runners, fn v -> v <= 0 end)
    |> validate.("log_level", @default_log_level, fn v -> !Enum.member?(@log_levels, v) end)
  end
end
