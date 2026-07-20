defmodule Pip.DecisionEngine do
  @moduledoc """
  The DecisionEngine context.

  Manages product scoring (11-dimension weighted algorithm) and
  multi-stage approval workflows.

  ## Scoring Dimensions
  1. Market Potential       (weight: 15%)
  2. Financial Viability    (weight: 15%)
  3. Supplier Reliability   (weight: 12%)
  4. Regulatory Compliance  (weight: 12%)
  5. Profit Margin          (weight: 12%)
  6. Demand Confidence      (weight: 10%)
  7. Storage Feasibility    (weight: 8%)
  8. Brand Fit              (weight: 8%)
  9. Risk Level             (weight: 5%)
  10. Time to Market        (weight: 2%)
  11. Sustainability         (weight: 1%)

  ## Approval Workflow
  Stage 1 → Department Head (approver_l1)
  Stage 2 → Senior Management (approver_l2)
  Stage 3 → C-Level (approver_l3)
  """

  import Ecto.Query, warn: false

  alias Pip.Repo

  alias Pip.DecisionEngine.{
    ProductScore,
    ScoreWeightConfig,
    ApprovalWorkflow,
    WorkflowStage,
    WorkflowComment
  }

  alias Pip.DecisionEngine.Scoring.ScoreCalculator
  alias Pip.Analysis.IntelligenceReport

  @doc "Calculates score from AI IntelligenceReport when available."
  def calculate_from_report(%IntelligenceReport{} = report, weights \\ %{}) do
    ScoreCalculator.calculate_from_report(report, weights)
  end

  @doc "Calculates and persists score from latest analysis report for a product."
  def calculate_from_analysis(product_id, user_id) do
    import Ecto.Query

    case latest_report_for_product(product_id) do
      nil ->
        calculate_and_store_score(product_id, user_id)

      report ->
        profile = Repo.get_by(Pip.ProductResearch.ProductProfile, product_id: product_id)

        if profile do
          weights = get_active_weights()
          score_data = ScoreCalculator.calculate_from_report(report, weights)

          %ProductScore{}
          |> ProductScore.changeset(
            Map.merge(score_data, %{
              product_profile_id: profile.id,
              calculated_by: user_id
            })
          )
          |> Repo.insert(
            on_conflict: {:replace_all_except, [:id, :inserted_at]},
            conflict_target: :product_profile_id
          )
          |> broadcast_change(:score_calculated)
        else
          {:error, :no_profile}
        end
    end
  end

  defp latest_report_for_product(product_id) do
    import Ecto.Query

    from(r in Pip.Analysis.AnalysisRun,
      where: r.product_id == ^product_id and r.status == "completed",
      order_by: [desc: r.version],
      limit: 1,
      preload: [:report]
    )
    |> Repo.one()
    |> case do
      nil -> nil
      run -> run.report
    end
  end

  @doc "Calculates and persists the score for a product profile."
  def calculate_score(profile_id, user_id) do
    profile = Pip.ProductResearch.get_profile_with_sections!(profile_id)
    weights = get_active_weights()

    score_data = ScoreCalculator.calculate(profile, weights)

    %ProductScore{}
    |> ProductScore.changeset(
      Map.merge(score_data, %{
        product_profile_id: profile_id,
        calculated_by: user_id
      })
    )
    |> Repo.insert(
      on_conflict: {:replace_all_except, [:id, :inserted_at]},
      conflict_target: :product_profile_id
    )
    |> broadcast_change(:score_calculated)
  end

  @doc "Calculates and stores a score by product_id (looks up profile automatically)."
  def calculate_and_store_score(product_id, user_id) do
    case Repo.get_by(Pip.ProductResearch.ProductProfile, product_id: product_id) do
      nil -> {:error, :no_profile}
      profile -> calculate_score(profile.id, user_id)
    end
  end

  @doc "Gets the current score for a product profile."
  def get_score(profile_id) do
    Repo.get_by(ProductScore, product_profile_id: profile_id)
  end

  @doc "Gets the active score weight configuration."
  def get_active_weights do
    Repo.one(
      from w in ScoreWeightConfig,
        where: w.is_active == true,
        order_by: [desc: w.inserted_at],
        limit: 1
    ) || ScoreWeightConfig.defaults()
  end

  @doc "Starts an approval workflow for a product. Used by ApprovalLive."
  def start_approval_workflow(product_id, user_id) do
    # Find score via profile
    score_id =
      case Repo.get_by(Pip.ProductResearch.ProductProfile, product_id: product_id) do
        nil ->
          nil

        profile ->
          case Repo.get_by(ProductScore, product_profile_id: profile.id) do
            nil -> nil
            score -> score.id
          end
      end

    initiate_workflow(product_id, score_id, user_id)
  end

  @doc "Advances a workflow to approved/rejected. Used by ApprovalLive."
  def advance_approval(workflow_id, decision, user_id, comment \\ nil) do
    workflow = Repo.get!(ApprovalWorkflow, workflow_id)
    decide_stage(workflow_id, workflow.current_stage, decision, user_id, comment)
  end

  # ── Approval Workflows ────────────────────────────────────────────────────

  @doc "Initiates an approval workflow for an approved score."
  def initiate_workflow(product_id, score_id, initiated_by_user_id) do
    Repo.transaction(fn ->
      {:ok, workflow} =
        %ApprovalWorkflow{}
        |> ApprovalWorkflow.changeset(%{
          product_id: product_id,
          product_score_id: score_id,
          initiated_by: initiated_by_user_id,
          current_stage: 1,
          status: :pending
        })
        |> Repo.insert()

      # Create the 3 workflow stages
      Enum.each(1..3, fn stage_num ->
        %WorkflowStage{}
        |> WorkflowStage.changeset(%{
          workflow_id: workflow.id,
          stage_number: stage_num,
          status: if(stage_num == 1, do: :pending, else: :waiting),
          required_role: stage_role(stage_num)
        })
        |> Repo.insert!()
      end)

      workflow
    end)
  end

  @doc "Records an approval decision on a workflow stage."
  def decide_stage(workflow_id, stage_number, decision, approver_user_id, comment \\ nil) do
    Repo.transaction(fn ->
      workflow = Repo.get!(ApprovalWorkflow, workflow_id)
      stage = get_stage!(workflow_id, stage_number)

      {:ok, _updated_stage} =
        stage
        |> WorkflowStage.decision_changeset(%{
          status: decision,
          decided_by: approver_user_id,
          decided_at: DateTime.utc_now()
        })
        |> Repo.update()

      if comment do
        %WorkflowComment{}
        |> WorkflowComment.changeset(%{
          workflow_id: workflow_id,
          stage_id: stage.id,
          user_id: approver_user_id,
          comment: comment,
          decision: decision
        })
        |> Repo.insert!()
      end

      advance_workflow(workflow, decision, stage_number)
    end)
    |> broadcast_result(:workflow_updated)
  end

  @doc "Lists pending workflows for a user based on their approver role."
  def list_pending_for_user(%Pip.Accounts.User{} = user) do
    role_stage = user_approver_stage(user)

    from(w in ApprovalWorkflow,
      join: s in WorkflowStage,
      on: s.workflow_id == w.id and s.stage_number == w.current_stage,
      where: w.status == :pending and s.required_role == ^role_stage,
      order_by: [asc: w.inserted_at],
      preload: [:product, :product_score, stages: :comments]
    )
    |> Repo.all()
  end

  @doc "Lists all workflows with their current status."
  def list_workflows(params \\ %{}) do
    from(w in ApprovalWorkflow,
      order_by: [desc: w.inserted_at],
      preload: [:product, :stages]
    )
    |> apply_workflow_filters(params)
    |> Repo.all()
  end

  # ── Private ───────────────────────────────────────────────────────────────

  defp get_stage!(workflow_id, stage_number) do
    Repo.get_by!(WorkflowStage, workflow_id: workflow_id, stage_number: stage_number)
  end

  defp advance_workflow(workflow, :approved, stage_number) when stage_number < 3 do
    # Advance to next stage
    next_stage = stage_number + 1

    get_stage!(workflow.id, next_stage)
    |> WorkflowStage.changeset(%{status: :pending})
    |> Repo.update!()

    workflow
    |> ApprovalWorkflow.changeset(%{current_stage: next_stage})
    |> Repo.update!()
  end

  defp advance_workflow(workflow, :approved, 3) do
    # Final approval — mark workflow and product as approved
    workflow
    |> ApprovalWorkflow.changeset(%{status: :approved, completed_at: DateTime.utc_now()})
    |> Repo.update!()

    Pip.Catalog.transition_status(
      Pip.Catalog.get_product!(workflow.product_id),
      :approved
    )
  end

  defp advance_workflow(workflow, :rejected, _stage) do
    workflow
    |> ApprovalWorkflow.changeset(%{status: :rejected, completed_at: DateTime.utc_now()})
    |> Repo.update!()

    Pip.Catalog.transition_status(
      Pip.Catalog.get_product!(workflow.product_id),
      :rejected
    )
  end

  defp stage_role(1), do: "approver_l1"
  defp stage_role(2), do: "approver_l2"
  defp stage_role(3), do: "approver_l3"

  defp user_approver_stage(%Pip.Accounts.User{roles: roles}) when is_list(roles) do
    cond do
      Enum.any?(roles, &(&1.slug == "approver_l1")) -> "approver_l1"
      Enum.any?(roles, &(&1.slug == "approver_l2")) -> "approver_l2"
      Enum.any?(roles, &(&1.slug == "approver_l3")) -> "approver_l3"
      true -> nil
    end
  end

  defp apply_workflow_filters(query, params) do
    Enum.reduce(params, query, fn
      {"status", status}, q when is_binary(status) and status != "" ->
        from w in q, where: w.status == ^String.to_existing_atom(status)

      _other, q ->
        q
    end)
  end

  defp broadcast_change({:ok, result} = r, event) do
    Phoenix.PubSub.broadcast(Pip.PubSub, "decision_engine", {event, result})
    r
  end

  defp broadcast_change(error, _), do: error

  defp broadcast_result({:ok, result} = r, event) do
    Phoenix.PubSub.broadcast(Pip.PubSub, "decision_engine", {event, result})
    r
  end

  defp broadcast_result(error, _), do: error
end
