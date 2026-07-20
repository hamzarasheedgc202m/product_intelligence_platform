defmodule PipWeb.Router do
  use PipWeb, :router

  # -- Pipelines ----------------------------------------------------------------

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {PipWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug PipWeb.Plugs.AuthPlug
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  pipeline :require_auth do
    plug PipWeb.Plugs.RequireAuthPlug
  end

  pipeline :require_admin do
    plug PipWeb.Plugs.RequireAdminPlug
  end

  # -- Public routes (no auth) ------------------------------------------------

  scope "/", PipWeb do
    pipe_through :browser

    get "/", PageController, :home
    get "/login", SessionController, :new
    post "/login", SessionController, :create
    delete "/logout", SessionController, :delete
  end

  # -- Authenticated routes (LiveView) ----------------------------------------

  scope "/", PipWeb do
    pipe_through [:browser, :require_auth]

    # Dashboard
    live "/dashboard", Live.Dashboard.IndexLive, :index

    # AI Product Analysis (primary workflow)
    live "/analyze", Live.Analyze.AnalyzeLive, :index
    live "/analyze/history", Live.Analyze.HistoryLive, :index
    live "/analyze/dashboard", Live.Analyze.MarketIntelligenceDashboardLive, :index
    live "/analyze/:run_id", Live.Analyze.ReportLive, :show

    # Catalog - product CRUD
    live "/products", Live.Catalog.ProductListLive, :index
    live "/products/new", Live.Catalog.ProductFormLive, :new
    live "/products/:id", Live.Catalog.ProductShowLive, :show
    live "/products/:id/edit", Live.Catalog.ProductFormLive, :edit
    live "/categories", Live.Catalog.CategoryListLive, :index

    # Product Research - 14-section profiling
    live "/products/:id/profile", Live.Research.ProfileRootLive, :show
    live "/products/:id/profile/basic", Live.Research.ProfileBasicLive, :edit
    live "/products/:id/profile/quality", Live.Research.ProfileQualityLive, :edit
    live "/products/:id/profile/pricing", Live.Research.ProfilePricingLive, :edit
    live "/products/:id/profile/procurement", Live.Research.ProfileProcurementLive, :edit
    live "/products/:id/profile/storage", Live.Research.ProfileStorageLive, :edit
    live "/products/:id/profile/packaging", Live.Research.ProfilePackagingLive, :edit
    live "/products/:id/profile/demand", Live.Research.ProfileDemandLive, :edit
    live "/products/:id/profile/audience", Live.Research.ProfileAudienceLive, :edit
    live "/products/:id/profile/compliance", Live.Research.ProfileComplianceLive, :edit
    live "/products/:id/profile/inventory", Live.Research.ProfileInventoryLive, :edit
    live "/products/:id/profile/branding", Live.Research.ProfileBrandingLive, :edit
    live "/products/:id/profile/risk", Live.Research.ProfileRiskLive, :edit
    live "/products/:id/profile/financials", Live.Research.ProfileFinancialsLive, :edit
    live "/products/:id/profile/growth", Live.Research.ProfileGrowthLive, :edit

    # Decision Engine - scoring & approvals
    live "/products/:id/score", Live.Decision.ScoreLive, :show
    live "/products/:id/approve", Live.Decision.ApprovalLive, :show
    live "/approvals", Live.Decision.ApprovalQueueLive, :index

    # AI Generation
    live "/products/:id/ai", Live.AI.AIOutputLive, :show

    # ERP Sync
    live "/erp", Live.ERP.SyncDashboardLive, :index
    live "/erp/:id", Live.ERP.SyncJobLive, :show

    # Reports
    live "/reports", Live.Reports.ReportsLive, :index

    # Market listings (live search aggregation)
    live "/market/listings", Live.Market.ListingsLive, :index
    live "/market/suppliers/:id", Live.Market.SupplierLive, :show

    # Profile (current user)
    live "/profile", Live.Auth.ProfileLive, :edit
  end

  # -- Admin routes -------------------------------------------------------------

  scope "/admin", PipWeb do
    pipe_through [:browser, :require_admin]

    live "/", Live.Admin.DashboardLive, :index
    live "/users", Live.Admin.UserListLive, :index
    live "/users/new", Live.Admin.UserFormLive, :new
    live "/users/:id", Live.Admin.UserFormLive, :edit
    live "/roles", Live.Admin.RoleLive, :index
    live "/audit", Live.Admin.AuditLogLive, :index
    live "/settings", Live.Admin.SettingsLive, :index
    live "/weights", Live.Admin.ScoreWeightsLive, :index
  end

  # -- Dev routes ---------------------------------------------------------------

  if Application.compile_env(:pip, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser
      live_dashboard "/dashboard", metrics: PipWeb.Telemetry
    end
  end
end
