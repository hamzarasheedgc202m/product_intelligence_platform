defmodule Pip.Repo.Migrations.CreateAiOutputs do
  use Ecto.Migration

  def change do
    create table(:ai_outputs, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :output_type, :string, null: false
      add :status, :string, default: "pending"
      add :content, :map
      add :raw_response, :text
      add :model_used, :string
      add :prompt_tokens, :integer
      add :completion_tokens, :integer
      add :generation_ms, :integer
      add :error_message, :text
      add :version, :integer, default: 1

      add :product_id, references(:products, type: :binary_id, on_delete: :delete_all),
        null: false

      add :requested_by, references(:users, type: :binary_id, on_delete: :nilify_all)
      timestamps(type: :utc_datetime_usec)
    end

    create index(:ai_outputs, [:product_id])
    create index(:ai_outputs, [:product_id, :output_type])
    create index(:ai_outputs, [:status])
  end
end
