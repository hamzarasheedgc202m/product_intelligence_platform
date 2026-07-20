defmodule PipWeb.Live.Admin.ScoreWeightsLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_admin}
  alias Pip.DecisionEngine.ScoreWeightConfig
  alias Pip.Repo
  import Ecto.Query

  @impl true
  def mount(_params, _session, socket) do
    configs = from(c in ScoreWeightConfig, order_by: [desc: c.inserted_at]) |> Repo.all()
    active = Enum.find(configs, & &1.is_active)
    cs = ScoreWeightConfig.changeset(active || %ScoreWeightConfig{}, %{})

    {:ok,
     socket
     |> assign(:page_title, "Score Weights")
     |> assign(:configs, configs)
     |> assign(:active, active)
     |> assign(:form, to_form(cs))}
  end

  @impl true
  def handle_event("validate", %{"score_weight_config" => params}, socket) do
    cs =
      (socket.assigns.active || %ScoreWeightConfig{})
      |> ScoreWeightConfig.changeset(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(cs))}
  end

  def handle_event("save", %{"score_weight_config" => params}, socket) do
    result =
      if socket.assigns.active do
        socket.assigns.active |> ScoreWeightConfig.changeset(params) |> Repo.update()
      else
        %ScoreWeightConfig{}
        |> ScoreWeightConfig.changeset(Map.put(params, "is_active", "true"))
        |> Repo.insert()
      end

    case result do
      {:ok, config} ->
        {:noreply, socket |> assign(:active, config) |> put_flash(:info, "Score weights saved.")}

      {:error, cs} ->
        {:noreply, assign(socket, :form, to_form(cs))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="max-w-2xl space-y-5">
        <h1 class="text-2xl font-bold">Score Weight Configuration</h1>
        <p class="text-base-content/60 text-sm">
          All 11 dimension weights must sum to exactly 1.00 (100%).
        </p>
        <.form for={@form} phx-change="validate" phx-submit="save" class="card bg-base-200 shadow-sm">
          <div class="card-body p-5 space-y-3">
            <div class="form-control">
              <label class="label"><span class="label-text">Config Name</span></label>
              <.input field={@form[:name]} type="text" class="input input-bordered w-full" />
            </div>
            <div class="grid sm:grid-cols-2 gap-3">
              <%= for field <- [:market_potential, :financial_viability, :supplier_reliability, :regulatory_compliance, :profit_margin, :demand_confidence, :storage_feasibility, :brand_fit, :risk_level, :time_to_market, :sustainability] do %>
                <div class="form-control">
                  <label class="label">
                    <span class="label-text text-xs">
                      {field |> to_string() |> String.replace("_", " ") |> String.capitalize()}
                    </span>
                  </label>
                  <.input
                    field={@form[field]}
                    type="number"
                    step="0.01"
                    min="0"
                    max="1"
                    class="input input-bordered input-sm w-full"
                  />
                </div>
              <% end %>
            </div>
          </div>
          <div class="flex justify-end px-5 py-3 border-t border-base-300">
            <button type="submit" class="btn btn-primary btn-sm">Save Configuration</button>
          </div>
        </.form>
      </div>
    </Layouts.app>
    """
  end
end
