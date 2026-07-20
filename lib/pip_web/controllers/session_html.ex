defmodule PipWeb.SessionHTML do
  use PipWeb, :html

  def new(assigns) do
    ~H"""
    <!DOCTYPE html>
    <html lang="en" class="h-full">
      <head>
        <meta charset="utf-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <meta name="csrf-token" content={get_csrf_token()} />
        <title>Sign In · PIP</title>
        <link rel="preconnect" href="https://fonts.googleapis.com" />
        <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
        <link
          href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&display=swap"
          rel="stylesheet"
        />
        <link phx-track-static rel="stylesheet" href={~p"/assets/css/app.css"} />
        <script defer phx-track-static type="text/javascript" src={~p"/assets/js/app.js"}>
        </script>
      </head>
      <body class="h-full bg-base-100">
        <div class="min-h-screen flex">
          <%!-- Left panel — branding --%>
          <div class="hidden lg:flex lg:w-1/2 bg-gradient-to-br from-indigo-600 via-purple-600 to-blue-700 flex-col justify-between p-12">
            <div>
              <div class="flex items-center gap-3">
                <div class="w-10 h-10 bg-white/20 rounded-xl flex items-center justify-center">
                  <svg
                    class="w-6 h-6 text-white"
                    fill="none"
                    stroke="currentColor"
                    viewBox="0 0 24 24"
                  >
                    <path
                      stroke-linecap="round"
                      stroke-linejoin="round"
                      stroke-width="2"
                      d="M9 19v-6a2 2 0 00-2-2H5a2 2 0 00-2 2v6a2 2 0 002 2h2a2 2 0 002-2zm0 0V9a2 2 0 012-2h2a2 2 0 012 2v10m-6 0a2 2 0 002 2h2a2 2 0 002-2m0 0V5a2 2 0 012-2h2a2 2 0 012 2v14a2 2 0 01-2 2h-2a2 2 0 01-2-2z"
                    />
                  </svg>
                </div>
                <span class="text-white font-bold text-xl">Product Intelligence Platform</span>
              </div>
            </div>

            <div class="space-y-6">
              <h1 class="text-4xl font-bold text-white leading-tight">
                Intelligent product decisions,<br />
                <span class="text-indigo-200">powered by data & AI</span>
              </h1>
              <p class="text-indigo-100 text-lg leading-relaxed">
                Research, score, and approve products with confidence.
                Seamlessly sync to ERPNext when ready.
              </p>

              <div class="grid grid-cols-3 gap-4 pt-4">
                <div class="bg-white/10 rounded-xl p-4">
                  <div class="text-2xl font-bold text-white">5K+</div>
                  <div class="text-indigo-200 text-sm">Products managed</div>
                </div>
                <div class="bg-white/10 rounded-xl p-4">
                  <div class="text-2xl font-bold text-white">14</div>
                  <div class="text-indigo-200 text-sm">Profile sections</div>
                </div>
                <div class="bg-white/10 rounded-xl p-4">
                  <div class="text-2xl font-bold text-white">11</div>
                  <div class="text-indigo-200 text-sm">Score dimensions</div>
                </div>
              </div>
            </div>

            <p class="text-indigo-300 text-sm">© 2026 Product Intelligence Platform</p>
          </div>

          <%!-- Right panel — login form --%>
          <div class="flex-1 flex items-center justify-center p-8">
            <div class="w-full max-w-md space-y-8">
              <div class="text-center lg:text-left">
                <div class="flex items-center justify-center lg:justify-start gap-3 mb-6 lg:hidden">
                  <div class="w-10 h-10 bg-indigo-600 rounded-xl flex items-center justify-center">
                    <svg
                      class="w-6 h-6 text-white"
                      fill="none"
                      stroke="currentColor"
                      viewBox="0 0 24 24"
                    >
                      <path
                        stroke-linecap="round"
                        stroke-linejoin="round"
                        stroke-width="2"
                        d="M9 19v-6a2 2 0 00-2-2H5a2 2 0 00-2 2v6a2 2 0 002 2h2a2 2 0 002-2zm0 0V9a2 2 0 012-2h2a2 2 0 012 2v10m-6 0a2 2 0 002 2h2a2 2 0 002-2m0 0V5a2 2 0 012-2h2a2 2 0 012 2v14a2 2 0 01-2 2h-2a2 2 0 01-2-2z"
                      />
                    </svg>
                  </div>
                  <span class="font-bold text-xl">PIP</span>
                </div>
                <h2 class="text-3xl font-bold">Welcome back</h2>
                <p class="text-base-content/60 mt-2">Sign in to your account to continue</p>
              </div>

              <%= if @error_message do %>
                <div class="alert alert-error">
                  <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path
                      stroke-linecap="round"
                      stroke-linejoin="round"
                      stroke-width="2"
                      d="M12 8v4m0 4h.01M21 12a9 9 0 11-18 0 9 9 0 0118 0z"
                    />
                  </svg>
                  {@error_message}
                </div>
              <% end %>

              <form action={~p"/login"} method="post" class="space-y-5">
                <input type="hidden" name="_csrf_token" value={get_csrf_token()} />

                <div class="form-control">
                  <label class="label" for="user_email">
                    <span class="label-text font-medium">Email address</span>
                  </label>
                  <input
                    id="user_email"
                    type="email"
                    name="user[email]"
                    required
                    autocomplete="email"
                    class="input input-bordered w-full"
                    placeholder="you@company.com"
                  />
                </div>

                <div class="form-control">
                  <label class="label" for="user_password">
                    <span class="label-text font-medium">Password</span>
                  </label>
                  <input
                    id="user_password"
                    type="password"
                    name="user[password]"
                    required
                    autocomplete="current-password"
                    class="input input-bordered w-full"
                    placeholder="••••••••••••"
                  />
                </div>

                <div class="flex items-center justify-between">
                  <label class="label cursor-pointer gap-2">
                    <input
                      type="checkbox"
                      name="user[remember_me]"
                      class="checkbox checkbox-primary checkbox-sm"
                    />
                    <span class="label-text">Keep me signed in</span>
                  </label>
                </div>

                <button type="submit" class="btn btn-primary w-full">
                  Sign in
                  <svg class="w-4 h-4 ml-1" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path
                      stroke-linecap="round"
                      stroke-linejoin="round"
                      stroke-width="2"
                      d="M14 5l7 7m0 0l-7 7m7-7H3"
                    />
                  </svg>
                </button>
              </form>
            </div>
          </div>
        </div>
      </body>
    </html>
    """
  end
end
