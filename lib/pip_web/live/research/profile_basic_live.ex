defmodule PipWeb.Live.Research.ProfileBasicLive do
  @moduledoc "Profile section — Basic Information."

  use PipWeb.Live.Research.ProfileSectionBase,
    section: :basic_info,
    label: "Basic Information",
    schema: Pip.ProductResearch.ProfileBasicInfo,
    prev: nil,
    next: "/quality"

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="max-w-3xl space-y-6">
        <.section_header product={@product} label={@section_label} prev_path={@prev_path} />
        <.section_steps product={@product} current={@section_label} />

        <.form for={@form} phx-change="validate" phx-submit="save" class="card bg-base-200 shadow-sm">
          <div class="card-body p-6 space-y-5">
            <.section_title icon="hero-information-circle" label="Basic Information" />

            <div class="form-control">
              <label class="label">
                <span class="label-text font-medium">Full Product Name</span>
              </label>
              <.input
                field={@form[:product_full_name]}
                type="text"
                placeholder="e.g. Premium Olive Oil 500mL Extra Virgin"
                class="input input-bordered w-full"
              />
            </div>

            <div class="form-control">
              <label class="label">
                <span class="label-text font-medium">Product Description</span>
              </label>
              <.input
                field={@form[:product_description]}
                type="textarea"
                rows="3"
                placeholder="Describe the product in detail…"
                class="textarea textarea-bordered w-full"
              />
            </div>

            <div class="grid sm:grid-cols-2 gap-4">
              <div class="form-control">
                <label class="label"><span class="label-text font-medium">Category</span></label>
                <.input
                  field={@form[:product_category]}
                  type="text"
                  placeholder="e.g. Food & Beverage"
                  class="input input-bordered w-full"
                />
              </div>
              <div class="form-control">
                <label class="label"><span class="label-text font-medium">Sub-category</span></label>
                <.input
                  field={@form[:product_subcategory]}
                  type="text"
                  placeholder="e.g. Oils & Fats"
                  class="input input-bordered w-full"
                />
              </div>
            </div>

            <div class="form-control">
              <label class="label"><span class="label-text font-medium">Target Market</span></label>
              <.input
                field={@form[:target_market]}
                type="text"
                placeholder="e.g. Saudi Arabia, GCC region, health-conscious consumers"
                class="input input-bordered w-full"
              />
            </div>

            <div class="grid sm:grid-cols-2 gap-4">
              <div class="form-control">
                <label class="label">
                  <span class="label-text font-medium">Country of Origin</span>
                </label>
                <.input
                  field={@form[:origin_country]}
                  type="text"
                  placeholder="e.g. Spain"
                  class="input input-bordered w-full"
                />
              </div>
              <div class="form-control">
                <label class="label">
                  <span class="label-text font-medium">Manufacturer Name</span>
                </label>
                <.input
                  field={@form[:manufacturer_name]}
                  type="text"
                  placeholder="e.g. Aceitera del Sur"
                  class="input input-bordered w-full"
                />
              </div>
            </div>

            <div class="form-control">
              <label class="label">
                <span class="label-text font-medium">Manufacturer Website</span>
              </label>
              <.input
                field={@form[:manufacturer_website]}
                type="text"
                placeholder="https://example.com"
                class="input input-bordered w-full"
              />
            </div>

            <div class="form-control">
              <label class="label">
                <span class="label-text font-medium">
                  Unique Selling Points
                  <span class="text-base-content/40 font-normal">(comma-separated)</span>
                </span>
              </label>
              <.input
                field={@form[:unique_selling_points]}
                type="text"
                placeholder="Cold-pressed, No additives, Certified organic"
                class="input input-bordered w-full"
              />
            </div>

            <div class="form-control">
              <label class="label"><span class="label-text font-medium">Internal Notes</span></label>
              <.input
                field={@form[:notes]}
                type="textarea"
                rows="2"
                placeholder="Any internal notes for the team…"
                class="textarea textarea-bordered w-full"
              />
            </div>
          </div>
          <.form_footer product={@product} prev_path={@prev_path} next_path={@next_path} />
        </.form>
      </div>
    </Layouts.app>
    """
  end
end
