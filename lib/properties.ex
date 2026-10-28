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
          []
        else
          case Jason.decode(contents) do
            {:ok, repos} ->
              repos

            {:error, _} ->
              IO.puts("cythe: invalid json:\n#{contents}")
              []
          end
        end

      {:error, _} ->
        []
    end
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
