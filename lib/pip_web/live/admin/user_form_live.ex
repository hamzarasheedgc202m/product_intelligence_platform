defmodule PipWeb.Live.Admin.UserFormLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_admin}

  alias Pip.Accounts
  alias Pip.Accounts.User

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    user = Accounts.get_user!(id)
    all_roles = Accounts.list_roles()

    {:ok,
     socket
     |> assign(:page_title, "Edit User")
     |> assign(:user, user)
     |> assign(:all_roles, all_roles)
     |> assign(:form, to_form(User.profile_changeset(user, %{})))}
  end

  def mount(_params, _session, socket) do
    all_roles = Accounts.list_roles()

    {:ok,
     socket
     |> assign(:page_title, "New User")
     |> assign(:user, %User{})
     |> assign(:all_roles, all_roles)
     |> assign(:form, to_form(User.registration_changeset(%User{}, %{}, validate_email: false)))}
  end

  @impl true
  def handle_event("validate", %{"user" => params}, socket) do
    cs =
      socket.assigns.user
      |> if(socket.assigns.user.id,
        do: &User.profile_changeset/2,
        else: &User.registration_changeset(&1, &2, validate_email: false)
      ).(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(cs))}
  end

  def handle_event("save", %{"user" => params}, socket) do
    result =
      if socket.assigns.user.id do
        Accounts.update_user(socket.assigns.user, params)
      else
        Accounts.register_user(params)
      end

    case result do
      {:ok, _user} ->
        {:noreply, socket |> put_flash(:info, "User saved.") |> push_navigate(to: "/admin/users")}

      {:error, cs} ->
        {:noreply, assign(socket, :form, to_form(cs))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="max-w-xl space-y-6">
        <div class="flex items-center gap-3">
          <.link navigate="/admin/users" class="btn btn-ghost btn-sm btn-circle">
            <.icon name="hero-arrow-left" class="w-4 h-4" />
          </.link>
          <h1 class="text-2xl font-bold">{@page_title}</h1>
        </div>
        <.form for={@form} phx-change="validate" phx-submit="save" class="card bg-base-200 shadow-sm">
          <div class="card-body p-5 space-y-4">
            <div class="form-control">
              <label class="label"><span class="label-text">Full Name</span></label>
              <.input field={@form[:full_name]} type="text" class="input input-bordered w-full" />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">Email</span></label>
              <.input field={@form[:email]} type="email" class="input input-bordered w-full" />
            </div>
            <%= unless @user.id do %>
              <div class="form-control">
                <label class="label"><span class="label-text">Password</span></label>
                <.input field={@form[:password]} type="password" class="input input-bordered w-full" />
              </div>
            <% end %>
          </div>
          <div class="flex justify-between px-5 py-3 border-t border-base-300">
            <.link navigate="/admin/users" class="btn btn-ghost btn-sm">Cancel</.link>
            <button type="submit" class="btn btn-primary btn-sm">Save</button>
          </div>
        </.form>
      </div>
    </Layouts.app>
    """
  end
end
