defmodule Pip.Acquisition.Worker.AcquisitionWorker do
  @moduledoc "Oban worker skeleton for acquisition jobs."
  use Oban.Worker, queue: :acquisition, max_attempts: 5

  alias Pip.Acquisition.ConnectorManager
  alias Pip.Repo

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"connector_id" => connector_id}}) do
    connectors = ConnectorManager.list_connectors()

    case Enum.find(connectors, fn c -> c.id == connector_id end) do
      nil ->
        {:error, :connector_not_found}

      %{module: module, state: state} ->
        case module.fetch(state) do
          {:ok, items} ->
            # persist items (simplified)
            Enum.each(items, fn item ->
              Repo.insert!(%Pip.Acquisition.Schemas.ProductSource{
                payload: item,
                collected_at: DateTime.utc_now(),
                connector_id: connector_id
              })
            end)

            :ok

          {:error, reason} ->
            {:error, reason}
        end
    end
  end
end
