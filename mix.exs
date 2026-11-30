defmodule Cythe.MixProject do
  use Mix.Project

  def project do
    [
      app: :cythe,
      version: "0.1.0",
      elixir: "~> 1.19",
      start_permanent: Mix.env() == :prod,
      deps: deps()
    ]
  end

  def application do
    [
      extra_applications: [:logger],
      mod: {Cythe.System, []}
    ]
  end

  defp deps do
    [
      {:bandit, "~> 1.15"},
      {:httpoison, "~> 3.0"},
      {:jason, "~> 1.4"}
    ]
  end
end
