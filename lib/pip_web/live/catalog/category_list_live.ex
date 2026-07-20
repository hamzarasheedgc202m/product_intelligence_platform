defmodule PipWeb.Live.Catalog.CategoryListLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}

  alias Pip.Catalog
  alias Pip.Catalog.ProductCategory
  alias Pip.Repo
  import Ecto.Query

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Categories")
     |> assign(:show_form, false)
     |> assign(:editing, nil)
     |> assign(:form, to_form(ProductCategory.changeset(%ProductCategory{}, %{})))
     |> load_categories()}
  end

  defp load_categories(socket) do
    categories =
      from(c in ProductCategory, order_by: [asc: c.level, asc: c.sort_order])
      |> Repo.all()

    assign(socket, :categories, categories)
  end

  @impl true
  def handle_event("new", _params, socket) do
    {:noreply,
     socket
     |> assign(:show_form, true)
     |> assign(:editing, nil)
     |> assign(:form, to_form(ProductCategory.changeset(%ProductCategory{}, %{})))}
  end

  def handle_event("edit", %{"id" => id}, socket) do
    cat = Catalog.get_category!(id)

    {:noreply,
     socket
     |> assign(:show_form, true)
     |> assign(:editing, cat)
     |> assign(:form, to_form(ProductCategory.changeset(cat, %{})))}
  end

  def handle_event("cancel", _params, socket) do
    {:noreply, assign(socket, :show_form, false)}
  end

  def handle_event("validate", %{"product_category" => params}, socket) do
    cat = socket.assigns.editing || %ProductCategory{}

    cs =
      cat
      |> ProductCategory.changeset(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(cs))}
  end

  def handle_event("save", %{"product_category" => params}, socket) do
    result =
      if socket.assigns.editing do
        Catalog.update_category(socket.assigns.editing, params)
      else
        Catalog.create_category(params)
      end

    case result do
      {:ok, _cat} ->
        {:noreply,
         socket
         |> assign(:show_form, false)
         |> put_flash(:info, "Category saved.")
         |> load_categories()}

      {:error, cs} ->
        {:noreply, assign(socket, :form, to_form(cs))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="space-y-5">
        <div class="flex items-center justify-between">
          <h1 class="text-2xl font-bold">Categories</h1>
          <button phx-click="new" class="btn btn-primary btn-sm gap-2">
            <.icon name="hero-plus" class="w-4 h-4" /> New Category
          </button>
        </div>

        <%= if @show_form do %>
          <div class="card bg-base-200 shadow-sm">
            <div class="card-body p-5">
              <h2 class="font-semibold mb-4">
                {if @editing, do: "Edit Category", else: "New Category"}
              </h2>
              <.form for={@form} phx-change="validate" phx-submit="save" class="space-y-4">
                <div class="grid sm:grid-cols-2 gap-4">
                  <div class="form-control">
                    <label class="label"><span class="label-text">Name *</span></label>
                    <.input field={@form[:name]} type="text" class="input input-bordered w-full" />
                  </div>
                  <div class="form-control">
                    <label class="label"><span class="label-text">Arabic Name</span></label>
                    <.input
                      field={@form[:name_ar]}
                      type="text"
                      dir="rtl"
                      class="input input-bordered w-full"
                    />
                  </div>
                </div>
                <div class="grid sm:grid-cols-2 gap-4">
                  <div class="form-control">
                    <label class="label"><span class="label-text">Parent Category</span></label>
                    <.input
                      field={@form[:parent_id]}
                      type="select"
                      class="select select-bordered w-full"
                      options={
                        [{"None (top-level)", nil}] ++
                          Enum.map(Enum.filter(@categories, &(&1.level < 3)), &{"#{&1.name}", &1.id})
                      }
                    />
                  </div>
                  <div class="form-control">
                    <label class="label"><span class="label-text">Sort Order</span></label>
                    <.input
                      field={@form[:sort_order]}
                      type="number"
                      class="input input-bordered w-full"
                    />
                  </div>
                </div>
                <div class="flex gap-2 justify-end">
                  <button type="button" phx-click="cancel" class="btn btn-ghost btn-sm">
                    Cancel
                  </button>
                  <button type="submit" class="btn btn-primary btn-sm">Save</button>
                </div>
              </.form>
            </div>
          </div>
        <% end %>

        <div class="card bg-base-200 shadow-sm overflow-hidden">
          <table class="table table-sm w-full">
            <thead>
              <tr class="border-b border-base-300">
                <th>Name</th>
                <th>Level</th>
                <th>Parent</th>
                <th class="text-right">Actions</th>
              </tr>
            </thead>
            <tbody>
              <%= for cat <- @categories do %>
                <tr class="hover border-b border-base-300/50">
                  <td class={"pl-#{(cat.level - 1) * 4 + 4}"}>
                    <span class="font-medium">{cat.name}</span>
                    <%= if cat.name_ar do %>
                      <span class="text-xs text-base-content/50 ml-2" dir="rtl">{cat.name_ar}</span>
                    <% end %>
                  </td>
                  <td><span class="badge badge-ghost badge-sm">L{cat.level}</span></td>
                  <td class="text-sm text-base-content/60">
                    {if cat.parent_id, do: "↳ sub", else: "Top-level"}
                  </td>
                  <td class="text-right">
                    <button phx-click="edit" phx-value-id={cat.id} class="btn btn-ghost btn-xs">
                      <.icon name="hero-pencil-square" class="w-3.5 h-3.5" />
                    </button>
                  </td>
                </tr>
              <% end %>
            </tbody>
          </table>
        </div>
      </div>
    </Layouts.app>
    """
  end
end
