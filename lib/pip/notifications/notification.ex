defmodule Pip.Notifications.Notification do
  @moduledoc "In-app notification record."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  @types ~w[approval_request approval_decision score_ready ai_ready erp_sync_done system]a

  schema "notifications" do
    field :type, Ecto.Enum, values: @types
    field :title, :string
    field :message, :string
    field :link_url, :string
    field :read_at, :utc_datetime_usec
    field :metadata, :map, default: %{}

    belongs_to :user, Pip.Accounts.User

    timestamps(updated_at: false)
  end

  def changeset(notif, attrs) do
    notif
    |> cast(attrs, [:user_id, :type, :title, :message, :link_url, :metadata])
    |> validate_required([:user_id, :type, :title, :message])
  end
end
