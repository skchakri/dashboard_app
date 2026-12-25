# One session per address. People sign in at their company's own address, so nothing has to be
# shared, and a cookie shared by the list of companies would hide the one set by signing in.
# The name is new because browsers may still hold the old, shared cookie.
Rails.application.config.session_store :cookie_store,
  key: "_dashboard_app_company_session",
  httponly: true,
  secure: Rails.env.production?
