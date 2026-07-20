defmodule PipWeb.Live.Admin.DashboardLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_admin}

  alias Pip.Repo

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Admin Dashboard")
     |> assign(:user_count, Repo.aggregate(Pip.Accounts.User, :count))
     |> assign(:product_count, Repo.aggregate(Pip.Catalog.Product, :count))
     |> assign(:audit_count, Repo.aggregate(Pip.Administration.AuditLog, :count))}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="space-y-5">
        <h1 class="text-2xl font-bold">Admin Dashboard</h1>
        <div class="grid sm:grid-cols-3 gap-4">
          <.link
            navigate="/admin/users"
            class="card bg-base-200 shadow-sm hover:shadow-md transition-shadow"
          >
            <div class="card-body p-4">
              <.icon name="hero-users" class="w-8 h-8 text-indigo-500 mb-2" />
              <p class="text-3xl font-black">{@user_count}</p>
              <p class="text-sm text-base-content/60">Users</p>
            </div>
          </.link>
          <.link
            navigate="/products"
            class="card bg-base-200 shadow-sm hover:shadow-md transition-shadow"
          >
            <div class="card-body p-4">
              <.icon name="hero-cube" class="w-8 h-8 text-purple-500 mb-2" />
              <p class="text-3xl font-black">{@product_count}</p>
              <p class="text-sm text-base-content/60">Products</p>
            </div>
          </.link>
          <.link
            navigate="/admin/audit"
            class="card bg-base-200 shadow-sm hover:shadow-md transition-shadow"
          >
            <div class="card-body p-4">
              <.icon name="hero-document-text" class="w-8 h-8 text-emerald-500 mb-2" />
              <p class="text-3xl font-black">{@audit_count}</p>
              <p class="text-sm text-base-content/60">Audit Events</p>
            </div>
          </.link>
        </div>
        <div class="grid sm:grid-cols-2 lg:grid-cols-4 gap-3">
          <.link navigate="/admin/users" class="btn btn-outline gap-2">
            <.icon name="hero-users" class="w-4 h-4" />Manage Users
          </.link>
          <.link navigate="/admin/roles" class="btn btn-outline gap-2">
            <.icon name="hero-shield-check" class="w-4 h-4" />Manage Roles
          </.link>
          <.link navigate="/admin/weights" class="btn btn-outline gap-2">
            <.icon name="hero-adjustments-horizontal" class="w-4 h-4" />Score Weights
          </.link>
          <.link navigate="/admin/settings" class="btn btn-outline gap-2">
            <.icon name="hero-cog-6-tooth" class="w-4 h-4" />Settings
          </.link>
        </div>
      </div>
    </Layouts.app>
    """
  end
end
