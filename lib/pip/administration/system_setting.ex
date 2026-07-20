defmodule Pip.Administration.SystemSetting do
  @moduledoc "System-wide configuration key-value store."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "system_settings" do
    field :key, :string
    field :value, :string
    field :description, :string
    field :is_sensitive, :boolean, default: false

    belongs_to :updated_by_user, Pip.Accounts.User, foreign_key: :updated_by

    timestamps()
  end

  def changeset(setting, attrs) do
    setting
    |> cast(attrs, [:key, :value, :description, :is_sensitive, :updated_by])
    |> validate_required([:key, :value])
    |> unique_constraint(:key)
  end
end
