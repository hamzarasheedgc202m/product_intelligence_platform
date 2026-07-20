defmodule PipWeb.Live.Catalog.ProductFormLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}

  alias Pip.Catalog
  alias Pip.Catalog.Product
  alias Pip.Repo
  import Ecto.Query

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    product = Catalog.get_product!(id)
    changeset = Product.update_changeset(product, %{})

    {:ok,
     socket
     |> assign(:page_title, "Edit Product")
     |> assign(:action, :edit)
     |> assign(:product, product)
     |> assign(:form, to_form(changeset))
     |> assign_reference_data()}
  end

  def mount(_params, _session, socket) do
    {:ok, push_navigate(socket, to: ~p"/analyze")}
  end

  defp assign_reference_data(socket) do
    categories =
      from(c in Pip.Catalog.ProductCategory,
        where: c.is_active == true,
        order_by: [asc: c.level, asc: c.sort_order]
      )
      |> Repo.all()

    socket
    |> assign(:categories, categories)
  end

  @impl true
  def handle_event("validate", %{"product" => params}, socket) do
    changeset =
      Product.update_changeset(socket.assigns.product, params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(changeset))}
  end

  def handle_event("save", %{"product" => params}, socket) do
    update_product(socket, params)
  end

  defp update_product(socket, params) do
    case Catalog.update_product(socket.assigns.product, params) do
      {:ok, product} ->
        {:noreply,
         socket
         |> put_flash(:info, "Product updated successfully.")
         |> push_navigate(to: "/products/#{product.id}")}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="max-w-3xl space-y-6">
        <div class="flex items-center gap-3">
          <.link navigate="/products" class="btn btn-ghost btn-sm btn-circle">
            <.icon name="hero-arrow-left" class="w-4 h-4" />
          </.link>
          <div>
            <h1 class="text-2xl font-bold">Edit Product</h1>
            <p class="text-base-content/60 text-sm">{@product.name}</p>
          </div>
        </div>

        <.form
          for={@form}
          phx-change="validate"
          phx-submit="save"
          id="product-edit-form"
          class="card bg-base-200 shadow-sm"
        >
          <div class="card-body space-y-5 p-6">
            <h2 class="card-title text-base border-b border-base-300 pb-3">Product Details</h2>

            <div class="grid sm:grid-cols-2 gap-4">
              <div class="form-control">
                <label class="label">
                  <span class="label-text font-medium">Product Name *</span>
                </label>
                <.input field={@form[:name]} type="text" class="input input-bordered w-full" />
              </div>
              <div class="form-control">
                <label class="label"><span class="label-text font-medium">Arabic Name</span></label>
                <.input
                  field={@form[:name_ar]}
                  type="text"
                  class="input input-bordered w-full"
                  dir="rtl"
                />
              </div>
            </div>

            <div class="grid sm:grid-cols-3 gap-4">
              <div class="form-control">
                <label class="label"><span class="label-text font-medium">Brand</span></label>
                <.input field={@form[:brand]} type="text" class="input input-bordered w-full" />
              </div>
              <div class="form-control">
                <label class="label"><span class="label-text font-medium">SKU</span></label>
                <.input
                  field={@form[:sku]}
                  type="text"
                  class="input input-bordered w-full font-mono text-sm"
                />
              </div>
              <div class="form-control">
                <label class="label"><span class="label-text font-medium">Barcode</span></label>
                <.input field={@form[:barcode]} type="text" class="input input-bordered w-full" />
              </div>
            </div>

            <div class="grid sm:grid-cols-3 gap-4">
              <div class="form-control">
                <label class="label"><span class="label-text font-medium">Category *</span></label>
                <.input
                  field={@form[:category_id]}
                  type="select"
                  class="select select-bordered w-full"
                  options={
                    [{"— Select category —", ""}] ++ Enum.map(@categories, &{cat_label(&1), &1.id})
                  }
                />
              </div>
              <div class="form-control">
                <label class="label"><span class="label-text font-medium">Product Type</span></label>
                <.input
                  field={@form[:product_type]}
                  type="select"
                  class="select select-bordered w-full"
                  options={[
                    {"Physical", "physical"},
                    {"Digital", "digital"},
                    {"Service", "service"},
                    {"Bundle", "bundle"}
                  ]}
                />
              </div>
              <div class="form-control">
                <label class="label">
                  <span class="label-text font-medium">Origin Country</span>
                </label>
                <.input
                  field={@form[:origin_country]}
                  type="text"
                  class="input input-bordered w-full"
                />
              </div>
            </div>

            <div class="form-control">
              <label class="label"><span class="label-text font-medium">Launch Date</span></label>
              <.input field={@form[:launch_date]} type="date" class="input input-bordered w-full" />
            </div>

            <div class="grid sm:grid-cols-2 gap-4">
              <div class="form-control">
                <label class="label"><span class="label-text font-medium">Description</span></label>
                <.input
                  field={@form[:description]}
                  type="textarea"
                  rows="3"
                  class="textarea textarea-bordered w-full"
                />
              </div>
              <div class="form-control">
                <label class="label">
                  <span class="label-text font-medium">Arabic Description</span>
                </label>
                <.input
                  field={@form[:description_ar]}
                  type="textarea"
                  rows="3"
                  class="textarea textarea-bordered w-full"
                  dir="rtl"
                />
              </div>
            </div>
          </div>

          <div class="flex items-center justify-between px-6 py-4 border-t border-base-300 bg-base-300/50">
            <.link navigate="/products" class="btn btn-ghost btn-sm">Cancel</.link>
            <button type="submit" class="btn btn-primary btn-sm gap-2">
              <.icon name="hero-check" class="w-4 h-4" /> Save Changes
            </button>
          </div>
        </.form>
      </div>
    </Layouts.app>
    """
  end

  defp cat_label(c) do
    prefix = String.duplicate("  ", c.level - 1)
    "#{prefix}#{c.name}"
  end
end
