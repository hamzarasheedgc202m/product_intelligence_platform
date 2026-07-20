defmodule Pip.MarketResearch.Workers.DedupeWorker do
  use Oban.Worker, queue: :default, max_attempts: 3

  require Logger

  alias Pip.MarketResearch.Dedupe

  @impl Oban.Worker
  def perform(_job) do
    Logger.info("Starting supplier dedupe pass")

    {:ok, report} = Dedupe.run()
    Logger.info("Dedupe completed: #{inspect(report)}")
    :ok
  end
end
