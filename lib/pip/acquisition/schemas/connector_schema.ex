defmodule Pip.Acquisition.Schemas.Connector do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  schema "connectors" do
    field :name, :string
    field :connector_type, :string
    field :config, :map
    field :auth, :map
    field :schedule, :map
    field :rate_limits, :map
    field :health, :string
    field :trust_score, :float
    field :data_quality_score, :float
    field :last_sync_at, :utc_datetime
    field :last_sync_duration_ms, :integer
    field :error_history, :map
    field :priority, :integer
    timestamps()
  end

  def changeset(connector, attrs) do
    connector
    |> cast(attrs, [
      :name,
      :connector_type,
      :config,
      :auth,
      :schedule,
      :rate_limits,
      :health,
      :trust_score,
      :data_quality_score,
      :last_sync_at,
      :last_sync_duration_ms,
      :error_history,
      :priority
    ])
    |> validate_required([:name, :connector_type, :config])
  end

  def with_encrypted_auth(changeset) do
    case get_change(changeset, :auth) do
      nil ->
        changeset

      auth_map when is_map(auth_map) ->
        encrypted = Pip.Secrets.encrypt_map(auth_map)
        put_change(changeset, :auth, %{"encrypted" => encrypted})
    end
  end

  def decrypt_auth(%__MODULE__{auth: %{"encrypted" => enc}}) when is_binary(enc) do
    try do
      Pip.Secrets.decrypt_map(enc)
    rescue
      _ -> nil
    end
  end

  def decrypt_auth(_), do: nil
end
