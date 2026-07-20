defmodule Pip.Notifications do
  @moduledoc """
  The Notifications context.
  Manages in-app and email notifications for platform events.
  """

  import Ecto.Query, warn: false
  alias Pip.Repo
  alias Pip.Notifications.Notification

  @doc "Creates a notification for a user."
  def create_notification(attrs) do
    %Notification{}
    |> Notification.changeset(attrs)
    |> Repo.insert()
    |> broadcast_to_user()
  end

  @doc "Marks a notification as read."
  def mark_read(%Notification{} = notif) do
    notif
    |> Ecto.Changeset.change(read_at: DateTime.utc_now())
    |> Repo.update()
  end

  @doc "Marks all unread notifications for a user as read."
  def mark_all_read(user_id) do
    from(n in Notification,
      where: n.user_id == ^user_id and is_nil(n.read_at)
    )
    |> Repo.update_all(set: [read_at: DateTime.utc_now()])
  end

  @doc "Returns unread notifications for a user."
  def list_unread(user_id) do
    from(n in Notification,
      where: n.user_id == ^user_id and is_nil(n.read_at),
      order_by: [desc: n.inserted_at],
      limit: 50
    )
    |> Repo.all()
  end

  @doc "Returns unread count for a user."
  def unread_count(user_id) do
    from(n in Notification,
      where: n.user_id == ^user_id and is_nil(n.read_at),
      select: count(n.id)
    )
    |> Repo.one()
  end

  defp broadcast_to_user({:ok, notif} = result) do
    Phoenix.PubSub.broadcast(
      Pip.PubSub,
      "notifications:#{notif.user_id}",
      {:new_notification, notif}
    )

    result
  end

  defp broadcast_to_user(error), do: error
end
