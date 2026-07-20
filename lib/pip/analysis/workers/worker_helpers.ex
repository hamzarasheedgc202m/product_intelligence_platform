defmodule Pip.Analysis.Workers.WorkerHelpers do
  @moduledoc "Shared helpers for analysis workers — fetch real data then AI synthesize."

  alias Pip.MarketResearch

  def fetch_and_synthesize(product_name, worker_type, evidence, schema_prompt) do
    MarketResearch.synthesize(product_name, worker_type, evidence, schema_prompt)
  end

  def merge_evidence(maps) when is_list(maps) do
    Enum.reduce(maps, %{}, fn map, acc ->
      Map.merge(acc, map, fn _k, v1, v2 ->
        cond do
          is_list(v1) and is_list(v2) -> v1 ++ v2
          is_map(v1) and is_map(v2) -> Map.merge(v1, v2)
          true -> v2 || v1
        end
      end)
    end)
  end
end
