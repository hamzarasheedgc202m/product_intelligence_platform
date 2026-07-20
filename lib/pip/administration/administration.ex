defmodule Pip.Administration do
  @moduledoc """
  The Administration context.

  Manages audit logs, system settings, and platform-wide configuration.
  All mutations in the system should be tracked here.
  """

  import Ecto.Query, warn: false

  alias Pip.Repo
  alias Pip.Administration.{AuditLog, SystemSetting}

  # ── Audit Logging ─────────────────────────────────────────────────────────

  @doc "Records an audit log entry. Call this after any significant action."
  def log(action, resource_type, resource_id, user_id, metadata \\ %{}) do
    %AuditLog{}
    |> AuditLog.changeset(%{
      action: action,
      resource_type: resource_type,
      resource_id: resource_id,
      user_id: user_id,
      metadata: metadata,
      performed_at: DateTime.utc_now()
    })
    |> Repo.insert()
  end

  @doc "Returns audit logs with optional filtering."
  def list_audit_logs(params \\ %{}) do
    from(a in AuditLog,
      order_by: [desc: a.performed_at],
      preload: [:user]
    )
    |> apply_audit_filters(params)
    |> Repo.all()
  end

  @doc "Returns audit logs for a specific resource."
  def list_resource_history(resource_type, resource_id) do
    from(a in AuditLog,
      where: a.resource_type == ^resource_type and a.resource_id == ^resource_id,
      order_by: [desc: a.performed_at],
      preload: [:user]
    )
    |> Repo.all()
  end

  # ── System Settings ────────────────────────────────────────────────────────

  @doc "Gets a system setting value by key."
  def get_setting(key, default \\ nil) do
    case Repo.get_by(SystemSetting, key: key) do
      nil -> default
      setting -> setting.value
    end
  end

  @doc "Sets a system setting value."
  def set_setting(key, value, user_id) do
    case Repo.get_by(SystemSetting, key: key) do
      nil ->
        %SystemSetting{}
        |> SystemSetting.changeset(%{key: key, value: value, updated_by: user_id})
        |> Repo.insert()

      existing ->
        existing
        |> SystemSetting.changeset(%{value: value, updated_by: user_id})
        |> Repo.update()
    end
  end

  @doc "Returns all system settings."
  def list_settings, do: Repo.all(SystemSetting)

  # ── Private ────────────────────────────────────────────────────────────────

  defp apply_audit_filters(query, params) do
    Enum.reduce(params, query, fn
      {"action", action}, q when is_binary(action) and action != "" ->
        from a in q, where: a.action == ^action

      {"resource_type", type}, q when is_binary(type) and type != "" ->
        from a in q, where: a.resource_type == ^type

      {"user_id", user_id}, q when is_binary(user_id) and user_id != "" ->
        from a in q, where: a.user_id == ^user_id

      {"from_date", date}, q when is_binary(date) and date != "" ->
        {:ok, dt, _offset} = DateTime.from_iso8601(date <> "T00:00:00Z")
        from a in q, where: a.performed_at >= ^dt

      _other, q ->
        q
    end)
  end
end
