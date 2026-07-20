defmodule PipWeb.Live.Research.SectionRenderer do
  @moduledoc """
  Shared render function AND shared function components for all 14 profile section LiveViews.
  Defined as a plain module so ~H compiles in a valid assigns context.
  """
  use PipWeb, :html

  # Default render/1 used by sections that don't override it
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="max-w-3xl space-y-6">
        <.section_header product={@product} label={@section_label} prev_path={@prev_path} />
        <.section_steps product={@product} current={@section_label} />

        <.form for={@form} phx-change="validate" phx-submit="save" class="card bg-base-200 shadow-sm">
          <div class="card-body p-6 space-y-4">
            <div class="text-center py-6 text-base-content/40">
              <.icon name="hero-clipboard-document-list" class="w-10 h-10 mx-auto mb-2" />
              <p class="text-sm">Form fields for this section are being customised.</p>
            </div>
          </div>
          <.form_footer product={@product} prev_path={@prev_path} next_path={@next_path} />
        </.form>
      </div>
    </Layouts.app>
    """
  end

  # ── Shared function components ──────────────────────────────────────────────

  attr :product, :map, required: true
  attr :label, :string, required: true
  attr :prev_path, :string, default: nil

  def section_header(assigns) do
    ~H"""
    <div class="flex items-center gap-3">
      <.link navigate={"/products/#{@product.id}/profile"} class="btn btn-ghost btn-sm btn-circle">
        <.icon name="hero-arrow-left" class="w-4 h-4" />
      </.link>
      <div class="flex-1">
        <h1 class="text-xl font-bold">{@label}</h1>
        <p class="text-base-content/60 text-sm">{@product.name}</p>
      </div>
      <.link navigate={"/products/#{@product.id}"} class="btn btn-ghost btn-xs gap-1">
        <.icon name="hero-cube" class="w-3 h-3" /> Product
      </.link>
    </div>
    """
  end

  attr :product, :map, required: true
  attr :current, :string, required: true

  def section_steps(assigns) do
    ~H"""
    <div class="flex items-center gap-1 overflow-x-auto pb-1 text-xs">
      <%= for {step_label, step_path} <- all_steps() do %>
        <% active? = @current == step_label %>
        <.link
          navigate={"/products/#{@product.id}/profile#{step_path}"}
          class={"px-2 py-1 rounded whitespace-nowrap border transition-all #{if active?, do: "bg-indigo-600 text-white border-indigo-600 font-semibold", else: "border-base-300 text-base-content/60 hover:border-indigo-400 hover:text-indigo-600"}"}
        >
          {step_label}
        </.link>
        <%= if step_path != "/growth" do %>
          <span class="text-base-content/20 shrink-0">›</span>
        <% end %>
      <% end %>
    </div>
    """
  end

  attr :icon, :string, required: true
  attr :label, :string, required: true

  def section_title(assigns) do
    ~H"""
    <div class="flex items-center gap-3 pb-3 border-b border-base-300">
      <div class="w-9 h-9 rounded-lg bg-indigo-100 dark:bg-indigo-900/30 flex items-center justify-center shrink-0">
        <.icon name={@icon} class="w-5 h-5 text-indigo-600" />
      </div>
      <div>
        <h2 class="font-semibold">{@label}</h2>
        <p class="text-xs text-base-content/50">All fields optional unless marked *</p>
      </div>
    </div>
    """
  end

  attr :product, :map, required: true
  attr :prev_path, :string, default: nil
  attr :next_path, :string, default: nil

  def form_footer(assigns) do
    ~H"""
    <div class="flex items-center justify-between px-6 py-4 border-t border-base-300 bg-base-300/30">
      <div class="flex gap-2">
        <%= if @prev_path do %>
          <.link
            navigate={"/products/#{@product.id}/profile#{@prev_path}"}
            class="btn btn-ghost btn-sm gap-1"
          >
            <.icon name="hero-arrow-left" class="w-4 h-4" /> Prev
          </.link>
        <% end %>
        <.link navigate={"/products/#{@product.id}/profile"} class="btn btn-ghost btn-sm">
          Overview
        </.link>
      </div>
      <button type="submit" class="btn btn-primary btn-sm gap-2">
        <.icon name="hero-check" class="w-4 h-4" />
        {if @next_path, do: "Save & Continue →", else: "Save Section"}
      </button>
    </div>
    """
  end

  # ── Helpers ────────────────────────────────────────────────────────────────

  defp all_steps do
    [
      {"Basic Info", "/basic"},
      {"Quality", "/quality"},
      {"Pricing", "/pricing"},
      {"Procurement", "/procurement"},
      {"Storage", "/storage"},
      {"Packaging", "/packaging"},
      {"Demand", "/demand"},
      {"Audience", "/audience"},
      {"Compliance", "/compliance"},
      {"Inventory", "/inventory"},
      {"Branding", "/branding"},
      {"Risk", "/risk"},
      {"Financials", "/financials"},
      {"Growth", "/growth"}
    ]
  end
end
