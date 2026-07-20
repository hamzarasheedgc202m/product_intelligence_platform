defmodule PipWeb.Live.Research.ProfileQualityLive do
  @moduledoc "Profile section — Quality Standards."
  use PipWeb.Live.Research.ProfileSectionBase,
    section: :quality,
    label: "Quality Standards",
    schema: Pip.ProductResearch.ProfileQuality,
    prev: "/basic",
    next: "/pricing"

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="max-w-3xl space-y-6">
        <.section_header product={@product} label={@section_label} prev_path={@prev_path} />
        <.section_steps product={@product} current={@section_label} />
        <.form for={@form} phx-change="validate" phx-submit="save" class="card bg-base-200 shadow-sm">
          <div class="card-body p-6 space-y-5">
            <.section_title icon="hero-star" label="Quality Standards" />

            <div class="grid sm:grid-cols-2 gap-4">
              <div class="form-control">
                <label class="label">
                  <span class="label-text font-medium">Shelf Life (days)</span>
                </label>
                <.input
                  field={@form[:shelf_life_days]}
                  type="number"
                  placeholder="e.g. 365"
                  class="input input-bordered w-full"
                />
              </div>
              <div class="form-control">
                <label class="label"><span class="label-text font-medium">Quality Grade</span></label>
                <.input
                  field={@form[:quality_grade]}
                  type="text"
                  placeholder="e.g. Grade A, Premium, Standard"
                  class="input input-bordered w-full"
                />
              </div>
            </div>

            <div class="form-control">
              <label class="label">
                <span class="label-text font-medium">Defect Tolerance (%)</span>
              </label>
              <.input
                field={@form[:defect_tolerance_pct]}
                type="number"
                placeholder="e.g. 2.5"
                class="input input-bordered w-full"
              />
            </div>

            <div class="form-control">
              <label class="label">
                <span class="label-text font-medium">
                  Quality Standards
                  <span class="text-base-content/40 font-normal">(comma-separated)</span>
                </span>
              </label>
              <.input
                field={@form[:quality_standards]}
                type="text"
                placeholder="e.g. ISO 9001, HACCP, GMP"
                class="input input-bordered w-full"
              />
            </div>

            <div class="form-control">
              <label class="label">
                <span class="label-text font-medium">
                  Certifications Held
                  <span class="text-base-content/40 font-normal">(comma-separated)</span>
                </span>
              </label>
              <.input
                field={@form[:certifications_held]}
                type="text"
                placeholder="e.g. Halal, Organic, ISO 22000"
                class="input input-bordered w-full"
              />
            </div>

            <div class="form-control">
              <label class="label">
                <span class="label-text font-medium">Testing Requirements</span>
              </label>
              <.input
                field={@form[:testing_requirements]}
                type="textarea"
                rows="3"
                placeholder="Describe lab tests, inspections, or certifications required…"
                class="textarea textarea-bordered w-full"
              />
            </div>

            <div class="form-control">
              <label class="label"><span class="label-text font-medium">Notes</span></label>
              <.input
                field={@form[:notes]}
                type="textarea"
                rows="2"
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
