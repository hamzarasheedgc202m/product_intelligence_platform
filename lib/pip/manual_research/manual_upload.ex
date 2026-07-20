defmodule Pip.ManualResearch.ManualUpload do
  @moduledoc "Tracks manual research file uploads (photos, invoices, PDFs, etc.)."
  use Ecto.Schema
  import Ecto.Changeset

  alias Pip.Accounts.User

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  @upload_types ~w(photo invoice price_list excel_sheet pdf_catalogue
    supplier_info market_survey voice_note video gps_location store_visit other)a
  @statuses ~w(uploaded processing completed failed)a

  schema "manual_uploads" do
    field :upload_type, Ecto.Enum, values: @upload_types
    field :file_name, :string
    field :file_path, :string
    field :file_size, :integer
    field :content_type, :string
    field :status, Ecto.Enum, values: @statuses, default: :uploaded
    field :processing_result, :map
    field :extracted_data, :map
    field :error, :string
    field :notes, :string

    belongs_to :research_job, Pip.Acquisition.Schemas.ResearchJob, foreign_key: :research_job_id
    belongs_to :uploaded_by_user, User, foreign_key: :uploaded_by_user_id

    timestamps()
  end

  def changeset(upload, attrs) do
    upload
    |> cast(attrs, [
      :upload_type,
      :file_name,
      :file_path,
      :file_size,
      :content_type,
      :status,
      :processing_result,
      :extracted_data,
      :error,
      :notes,
      :research_job_id,
      :uploaded_by_user_id
    ])
    |> validate_required([:upload_type, :file_name, :file_path])
    |> validate_inclusion(:upload_type, @upload_types)
  end

  def upload_type_options, do: @upload_types
end
