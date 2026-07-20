defmodule Pip.Acquisition.Connector do
  @moduledoc "Behaviour for data connectors (API, Feed, Crawler, Manual)."

  @type config :: map()
  @type state :: any()

  @callback init(config) :: {:ok, state()} | {:error, reason :: any}
  @callback fetch(state()) :: {:ok, [map()]} | {:error, reason :: any}
  @callback health(state()) :: :ok | {:error, reason :: any}

  defmacro __using__(_opts) do
    quote do
      @behaviour Pip.Acquisition.Connector

      def init(config), do: {:ok, config}
      def health(_), do: :ok

      defoverridable init: 1, health: 1
    end
  end
end
