defmodule Pip.Repo.Migrations.CreateProfileFutureGrowth do
  use Ecto.Migration

  def change do
    create table(:profile_future_growth, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :expansion_markets, {:array, :string}, default: []
      add :product_line_extensions, :text
      add :year1_target_units, :integer
      add :year2_target_units, :integer
      add :year3_target_units, :integer
      add :growth_strategy, :text
      add :innovation_roadmap, :text
      add :saved_by, :binary_id
      add :notes, :text

      add :profile_id, references(:product_profiles, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:profile_future_growth, [:profile_id])
  end
end
