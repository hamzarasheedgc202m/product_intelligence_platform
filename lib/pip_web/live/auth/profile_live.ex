defmodule PipWeb.Live.Auth.ProfileLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}
  alias Pip.Accounts
  alias Pip.Accounts.User

  @impl true
  def mount(_params, _session, socket) do
    user = socket.assigns.current_user

    {:ok,
     socket
     |> assign(:page_title, "My Profile")
     |> assign(:form, to_form(User.profile_changeset(user, %{})))}
  end

  @impl true
  def handle_event("validate", %{"user" => params}, socket) do
    cs =
      socket.assigns.current_user |> User.profile_changeset(params) |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(cs))}
  end

  def handle_event("save", %{"user" => params}, socket) do
    case Accounts.update_user(socket.assigns.current_user, params) do
      {:ok, user} ->
        {:noreply, socket |> assign(:current_user, user) |> put_flash(:info, "Profile updated.")}

      {:error, cs} ->
        {:noreply, assign(socket, :form, to_form(cs))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="max-w-lg space-y-6">
        <h1 class="text-2xl font-bold">My Profile</h1>
        <.form for={@form} phx-change="validate" phx-submit="save" class="card bg-base-200 shadow-sm">
          <div class="card-body p-5 space-y-4">
            <div class="form-control">
              <label class="label"><span class="label-text">Full Name</span></label>
              <.input field={@form[:full_name]} type="text" class="input input-bordered w-full" />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">Phone</span></label>
              <.input field={@form[:phone]} type="tel" class="input input-bordered w-full" />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">Email (read-only)</span></label>
              <input
                type="email"
                value={@current_user.email}
                disabled
                class="input input-bordered w-full opacity-60"
              />
            </div>
          </div>
          <div class="flex justify-end px-5 py-3 border-t border-base-300">
            <button type="submit" class="btn btn-primary btn-sm">Save Changes</button>
          </div>
        </.form>
      </div>
    </Layouts.app>
    """
  end
end
