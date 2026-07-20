defmodule Pip.Repo.Migrations.CreateProfileTargetAudience do
  use Ecto.Migration

  def change do
    create table(:profile_target_audience, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :age_range_min, :integer
      add :age_range_max, :integer
      add :gender_focus, :string
      add :income_bracket, :string
      add :lifestyle_tags, {:array, :string}, default: []
      add :geographic_focus, {:array, :string}, default: []
      add :channel_preference, {:array, :string}, default: []
      add :saved_by, :binary_id
      add :notes, :text

      add :profile_id, references(:product_profiles, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:profile_target_audience, [:profile_id])
  end
end
