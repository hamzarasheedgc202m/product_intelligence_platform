defmodule Pip.Repo do
  use Ecto.Repo,
    otp_app: :pip,
    adapter: Ecto.Adapters.Postgres
end
