defmodule Pip.MixProject do
  use Mix.Project

  def project do
    [
      app: :pip,
      version: "0.1.0",
      elixir: "~> 1.15",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      aliases: aliases(),
      deps: deps(),
      compilers: [:phoenix_live_view] ++ Mix.compilers(),
      listeners: [Phoenix.CodeReloader]
    ]
  end

  def application do
    [
      mod: {Pip.Application, []},
      extra_applications: [:logger, :runtime_tools]
    ]
  end

  def cli do
    [
      preferred_envs: [precommit: :test]
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp deps do
    [
      # ─── Core Phoenix ─────────────────────────────────────────────────
      {:phoenix, "~> 1.8.3"},
      {:phoenix_ecto, "~> 4.5"},
      {:ecto_sql, "~> 3.13"},
      {:postgrex, ">= 0.0.0"},
      {:phoenix_html, "~> 4.1"},
      {:phoenix_live_view, "~> 1.1.0"},
      {:phoenix_live_reload, "~> 1.2", only: :dev},
      {:phoenix_live_dashboard, "~> 0.8.3"},
      {:lazy_html, ">= 0.1.0", only: :test},

      # ─── Assets ───────────────────────────────────────────────────────
      {:esbuild, "~> 0.10", runtime: Mix.env() == :dev},
      {:tailwind, "~> 0.3", runtime: Mix.env() == :dev},
      {:heroicons,
       github: "tailwindlabs/heroicons",
       tag: "v2.2.0",
       sparse: "optimized",
       app: false,
       compile: false,
       depth: 1},

      # ─── Observability ────────────────────────────────────────────────
      {:telemetry_metrics, "~> 1.0"},
      {:telemetry_poller, "~> 1.0"},

      # ─── Core Utilities ───────────────────────────────────────────────
      {:gettext, "~> 1.0"},
      {:jason, "~> 1.2"},
      {:dns_cluster, "~> 0.2.0"},
      {:bandit, "~> 1.5"},

      # ─── Authentication ───────────────────────────────────────────────
      # phx.gen.auth scaffolds the token-based Accounts auth system
      {:bcrypt_elixir, "~> 3.0"},

      # ─── Authorization ────────────────────────────────────────────────
      # Policy-based authorization per DDD context — clean, testable
      {:bodyguard, "~> 2.4"},

      # ─── Background Jobs ─────────────────────────────────────────────
      # Queues: erp_sync, ai, notifications, default
      {:oban, "~> 2.19"},

      # ─── HTTP Client (ERPNext API + AI APIs) ─────────────────────────
      # Modern, composable — replaces HTTPoison for 2025+
      {:req, "~> 0.5"},

      # ─── Email ───────────────────────────────────────────────────────
      {:swoosh, "~> 1.16"},
      {:finch, "~> 0.19"},

      # ─── File Upload / S3 ────────────────────────────────────────────
      # S3-compatible storage: AWS S3 or self-hosted MinIO
      {:ex_aws, "~> 2.5"},
      {:ex_aws_s3, "~> 2.5"},
      {:hackney, "~> 1.20"},

      # ─── AI / LLM ────────────────────────────────────────────────────
      # GPT-4o for SWOT, strategy, pricing, risk — abstracted via AI context
      {:openai, "~> 0.6"},

      # ─── Slugify ─────────────────────────────────────────────────────
      {:slugify, "~> 1.3"},

      # ─── CSV Export ───────────────────────────────────────────────────
      {:csv, "~> 3.2"},

      # ─── Testing Factories ────────────────────────────────────────────
      {:ex_machina, "~> 2.8", only: [:dev, :test]},
      {:faker, "~> 0.18", only: [:dev, :test]},

      # ─── Dev / Test Utilities ────────────────────────────────────────
      {:floki, ">= 0.30.0"}
    ]
  end

  defp aliases do
    [
      setup: ["deps.get", "ecto.setup", "assets.setup", "assets.build"],
      "ecto.setup": ["ecto.create", "ecto.migrate", "run priv/repo/seeds.exs"],
      "ecto.reset": ["ecto.drop", "ecto.setup"],
      test: ["ecto.create --quiet", "ecto.migrate --quiet", "test"],
      "assets.setup": ["tailwind.install --if-missing", "esbuild.install --if-missing"],
      "assets.build": ["compile", "tailwind pip", "esbuild pip"],
      "assets.deploy": [
        "tailwind pip --minify",
        "esbuild pip --minify",
        "phx.digest"
      ],
      precommit: ["compile --warnings-as-errors", "deps.unlock --unused", "format", "test"]
    ]
  end
end
