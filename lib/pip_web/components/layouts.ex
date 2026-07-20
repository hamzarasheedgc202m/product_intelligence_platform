defmodule PipWeb.Layouts do
  @moduledoc "Application layouts — root and app (with sidebar nav)."
  use PipWeb, :html

  embed_templates "layouts/*"

  attr :flash, :map, required: true
  attr :current_user, :map, default: nil
  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <div class="min-h-screen flex bg-base-100">
      <%!-- Sidebar --%>
      <aside
        id="sidebar"
        class="hidden lg:flex flex-col w-64 bg-base-200 border-r border-base-300 fixed inset-y-0 z-30"
      >
        <%!-- Logo --%>
        <div class="flex items-center gap-3 px-6 py-5 border-b border-base-300">
          <div class="w-9 h-9 bg-gradient-to-br from-indigo-500 to-purple-600 rounded-xl flex items-center justify-center shadow">
            <svg class="w-5 h-5 text-white" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path
                stroke-linecap="round"
                stroke-linejoin="round"
                stroke-width="2"
                d="M9 19v-6a2 2 0 00-2-2H5a2 2 0 00-2 2v6a2 2 0 002 2h2a2 2 0 002-2zm0 0V9a2 2 0 012-2h2a2 2 0 012 2v10m-6 0a2 2 0 002 2h2a2 2 0 002-2m0 0V5a2 2 0 012-2h2a2 2 0 012 2v14a2 2 0 01-2 2h-2a2 2 0 01-2-2z"
              />
            </svg>
          </div>
          <div>
            <div class="font-bold text-sm leading-none">PIP</div>
            <div class="text-xs text-base-content/50 leading-none mt-0.5">Product Intelligence</div>
          </div>
        </div>

        <%!-- Navigation --%>
        <nav class="flex-1 px-3 py-4 space-y-1 overflow-y-auto">
          <.nav_item icon="hero-sparkles" label="AI Analysis" href="/analyze" />
          <.nav_item icon="hero-home" label="Dashboard" href="/dashboard" />
          <.nav_item icon="hero-cube" label="Products" href="/products" />
          <.nav_item icon="hero-clipboard-document-list" label="Approvals" href="/approvals" />
          <.nav_item icon="hero-arrow-path" label="ERP Sync" href="/erp" />
          <.nav_item icon="hero-chart-bar" label="Reports" href="/reports" />

          <div class="pt-4 pb-1">
            <p class="px-3 text-xs font-semibold text-base-content/40 uppercase tracking-wider">
              Admin
            </p>
          </div>

          <.nav_item icon="hero-users" label="Users" href="/admin/users" />
          <.nav_item icon="hero-shield-check" label="Roles" href="/admin/roles" />
          <.nav_item icon="hero-cog-6-tooth" label="Settings" href="/admin/settings" />
        </nav>

        <%!-- User footer --%>
        <div class="border-t border-base-300 px-3 py-3">
          <%= if @current_user do %>
            <div class="flex items-center gap-3 px-3 py-2 rounded-xl hover:bg-base-300 transition-colors">
              <div class="w-8 h-8 rounded-full bg-gradient-to-br from-indigo-400 to-purple-500 flex items-center justify-center text-white font-bold text-sm">
                {String.first(@current_user.full_name || "?")}
              </div>
              <div class="flex-1 min-w-0">
                <p class="text-sm font-medium truncate">{@current_user.full_name}</p>
                <p class="text-xs text-base-content/50 truncate">{@current_user.email}</p>
              </div>
              <.link
                href="/logout"
                method="delete"
                class="btn btn-ghost btn-xs btn-square"
                title="Sign out"
              >
                <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path
                    stroke-linecap="round"
                    stroke-linejoin="round"
                    stroke-width="2"
                    d="M17 16l4-4m0 0l-4-4m4 4H7m6 4v1a3 3 0 01-3 3H6a3 3 0 01-3-3V7a3 3 0 013-3h4a3 3 0 013 3v1"
                  />
                </svg>
              </.link>
            </div>
          <% end %>
        </div>
      </aside>

      <%!-- Main content area --%>
      <div class="flex-1 lg:pl-64 flex flex-col min-h-screen">
        <%!-- Top bar --%>
        <header class="sticky top-0 z-20 bg-base-100/80 backdrop-blur-sm border-b border-base-300 px-4 sm:px-6 h-14 flex items-center gap-4">
          <%!-- Mobile menu toggle --%>
          <button
            class="lg:hidden btn btn-ghost btn-sm btn-square"
            onclick="document.getElementById('sidebar').classList.toggle('hidden'); document.getElementById('sidebar').classList.toggle('flex');"
          >
            <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path
                stroke-linecap="round"
                stroke-linejoin="round"
                stroke-width="2"
                d="M4 6h16M4 12h16M4 18h16"
              />
            </svg>
          </button>

          <div class="flex-1" />

          <%!-- Theme toggle --%>
          <.theme_toggle />

          <%!-- Notifications placeholder --%>
          <button class="btn btn-ghost btn-sm btn-square relative">
            <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path
                stroke-linecap="round"
                stroke-linejoin="round"
                stroke-width="2"
                d="M15 17h5l-1.405-1.405A2.032 2.032 0 0118 14.158V11a6.002 6.002 0 00-4-5.659V5a2 2 0 10-4 0v.341C7.67 6.165 6 8.388 6 11v3.159c0 .538-.214 1.055-.595 1.436L4 17h5m6 0v1a3 3 0 11-6 0v-1m6 0H9"
              />
            </svg>
          </button>
        </header>

        <%!-- Page content --%>
        <main class="flex-1 p-4 sm:p-6">
          <.flash_group flash={@flash} />
          {render_slot(@inner_block)}
        </main>
      </div>
    </div>
    """
  end

  attr :icon, :string, required: true
  attr :label, :string, required: true
  attr :href, :string, required: true

  defp nav_item(assigns) do
    ~H"""
    <.link
      navigate={@href}
      class="flex items-center gap-3 px-3 py-2 rounded-xl text-sm font-medium text-base-content/70 hover:text-base-content hover:bg-base-300 transition-all group"
    >
      <.icon name={@icon} class="w-5 h-5 shrink-0 group-hover:text-indigo-500 transition-colors" />
      {@label}
    </.link>
    """
  end

  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :id, :string, default: "flash-group", doc: "the optional id of flash container"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} aria-live="polite" class="fixed top-4 right-4 z-50 space-y-2 max-w-sm">
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />

      <.flash
        id="client-error"
        kind={:error}
        title={gettext("We can't find the internet")}
        phx-disconnected={show(".phx-client-error #client-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title={gettext("Something went wrong!")}
        phx-disconnected={show(".phx-server-error #server-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#server-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end

  def theme_toggle(assigns) do
    ~H"""
    <div class="card relative flex flex-row items-center border-2 border-base-300 bg-base-300 rounded-full">
      <div class="absolute w-1/3 h-full rounded-full border-1 border-base-200 bg-base-100 brightness-200 left-0 [[data-theme=light]_&]:left-1/3 [[data-theme=dark]_&]:left-2/3 transition-[left]" />

      <button
        class="flex p-2 cursor-pointer w-1/3"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="system"
      >
        <.icon name="hero-computer-desktop-micro" class="size-4 opacity-75 hover:opacity-100" />
      </button>
      <button
        class="flex p-2 cursor-pointer w-1/3"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="light"
      >
        <.icon name="hero-sun-micro" class="size-4 opacity-75 hover:opacity-100" />
      </button>
      <button
        class="flex p-2 cursor-pointer w-1/3"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="dark"
      >
        <.icon name="hero-moon-micro" class="size-4 opacity-75 hover:opacity-100" />
      </button>
    </div>
    """
  end
end
