defmodule PipWeb.Live.Research.ProfileSectionBase do
  @moduledoc """
  Shared behaviour for all 14 profile section LiveViews.
  Provides mount/validate/save via __using__ macro.
  render/1 is handled by the PipWeb.Live.Research.SectionRenderer module.
  """

  defmacro __using__(opts) do
    section_key = Keyword.fetch!(opts, :section)
    section_label = Keyword.fetch!(opts, :label)
    schema_module = Keyword.fetch!(opts, :schema)
    prev_path = Keyword.get(opts, :prev)
    next_path = Keyword.get(opts, :next)

    quote do
      use PipWeb, :live_view

      import PipWeb.Live.Research.SectionRenderer,
        only: [section_header: 1, section_steps: 1, section_title: 1, form_footer: 1]

      on_mount {PipWeb.UserAuth, :require_authenticated_user}

      alias Pip.ProductResearch
      alias Pip.Catalog
      alias Pip.Repo

      @section_key unquote(section_key)
      @section_label unquote(section_label)
      @schema unquote(schema_module)
      @prev_path unquote(prev_path)
      @next_path unquote(next_path)

      @impl true
      def mount(%{"id" => product_id}, _session, socket) do
        product = Catalog.get_product!(product_id)

        profile =
          case Repo.get_by(Pip.ProductResearch.ProductProfile, product_id: product_id) do
            nil ->
              {:ok, p} =
                ProductResearch.get_or_create_profile(product_id, socket.assigns.current_user.id)

              p

            p ->
              p
          end

        section_data = Repo.get_by(@schema, profile_id: profile.id)

        attrs = if section_data, do: Map.from_struct(section_data), else: %{}
        changeset = @schema.changeset(section_data || struct(@schema), attrs)

        {:ok,
         socket
         |> assign(:page_title, "#{product.name} — #{@section_label}")
         |> assign(:product, product)
         |> assign(:profile, profile)
         |> assign(:section_data, section_data)
         |> assign(:form, to_form(changeset))
         |> assign(:section_key, @section_key)
         |> assign(:section_label, @section_label)
         |> assign(:prev_path, @prev_path)
         |> assign(:next_path, @next_path)}
      end

      @impl true
      def handle_event("validate", %{"profile_section" => params}, socket) do
        cs =
          (socket.assigns.section_data || struct(@schema))
          |> @schema.changeset(params)
          |> Map.put(:action, :validate)

        {:noreply, assign(socket, :form, to_form(cs))}
      end

      def handle_event("save", %{"profile_section" => params}, socket) do
        profile_id = socket.assigns.profile.id
        user_id = socket.assigns.current_user.id

        result =
          ProductResearch.save_section(
            @section_key,
            profile_id,
            params,
            user_id
          )

        case result do
          {:ok, _} ->
            socket = put_flash(socket, :info, "#{@section_label} saved.")
            next = @next_path

            if next do
              {:noreply,
               push_navigate(socket, to: "/products/#{socket.assigns.product.id}/profile#{next}")}
            else
              {:noreply,
               push_navigate(socket, to: "/products/#{socket.assigns.product.id}/profile")}
            end

          {:error, cs} ->
            {:noreply, assign(socket, :form, to_form(cs))}
        end
      end

      # Each section renders via the shared renderer
      @impl true
      def render(assigns) do
        PipWeb.Live.Research.SectionRenderer.render(assigns)
      end

      defoverridable render: 1
    end
  end
end
