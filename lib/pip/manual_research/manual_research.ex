defmodule Pip.ManualResearch do
  @moduledoc """
  Manual Research Module - handles researcher uploads of photos, invoices,
  price lists, Excel sheets, PDFs, supplier info, market surveys,
  voice notes, videos, GPS data, and store visit records.
  """

  import Ecto.Query
  alias Pip.Repo
  alias Pip.ManualResearch.ManualUpload

  def list_uploads(opts \\ []) do
    ManualUpload
    |> order_by([u], desc: u.inserted_at)
    |> filter_uploads(opts)
    |> Repo.all()
  end

  def get_upload!(id), do: Repo.get!(ManualUpload, id)

  def create_upload(attrs) do
    %ManualUpload{}
    |> ManualUpload.changeset(attrs)
    |> Repo.insert()
  end

  def update_upload(%ManualUpload{} = upload, attrs) do
    upload
    |> ManualUpload.changeset(attrs)
    |> Repo.update()
  end

  def process_upload(%ManualUpload{} = upload) do
    upload
    |> ManualUpload.changeset(%{status: :processing})
    |> Repo.update()
    |> case do
      {:ok, updated} ->
        result = extract_data_from_upload(updated)

        updated
        |> ManualUpload.changeset(%{
          status: :completed,
          extracted_data: result,
          processing_result: %{processed_at: DateTime.utc_now()}
        })
        |> Repo.update()

      error ->
        error
    end
  end

  defp extract_data_from_upload(%ManualUpload{upload_type: type, file_path: path}) do
    case type do
      :excel_sheet -> extract_from_excel(path)
      :pdf_catalogue -> extract_from_pdf(path)
      :price_list -> extract_from_price_list(path)
      :supplier_info -> extract_from_supplier_info(path)
      _ -> %{status: "manual_review_needed", extracted_at: DateTime.utc_now()}
    end
  end

  defp extract_from_excel(path) do
    case File.read(path) do
      {:ok, content} ->
        try do
          rows = content |> String.split("\n") |> Enum.map(&String.split(&1, ","))
          %{rows: rows, format: "csv", extracted_at: DateTime.utc_now()}
        rescue
          _ -> %{error: "Failed to parse Excel file"}
        end

      {:error, reason} ->
        %{error: "File read error: #{reason}"}
    end
  end

  defp extract_from_pdf(_path),
    do: %{status: "pdf_parsing_not_implemented", extracted_at: DateTime.utc_now()}

  defp extract_from_price_list(_path),
    do: %{status: "needs_manual_entry", extracted_at: DateTime.utc_now()}

  defp extract_from_supplier_info(_path),
    do: %{status: "needs_manual_entry", extracted_at: DateTime.utc_now()}

  def upload_stats do
    %{
      total: Repo.aggregate(ManualUpload, :count),
      uploaded: Repo.aggregate(from(u in ManualUpload, where: u.status == :uploaded), :count),
      processing: Repo.aggregate(from(u in ManualUpload, where: u.status == :processing), :count),
      completed: Repo.aggregate(from(u in ManualUpload, where: u.status == :completed), :count),
      failed: Repo.aggregate(from(u in ManualUpload, where: u.status == :failed), :count)
    }
  end

  defp filter_uploads(query, []), do: query

  defp filter_uploads(query, [{:status, status} | rest]) do
    query |> where([u], u.status == ^status) |> filter_uploads(rest)
  end

  defp filter_uploads(query, [{:upload_type, type} | rest]) do
    query |> where([u], u.upload_type == ^type) |> filter_uploads(rest)
  end

  defp filter_uploads(query, [{:user_id, uid} | rest]) do
    query |> where([u], u.uploaded_by_user_id == ^uid) |> filter_uploads(rest)
  end

  defp filter_uploads(query, [_ | rest]), do: filter_uploads(query, rest)
end
