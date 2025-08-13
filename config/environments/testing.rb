Migration::Application.configure do
  # Settings specified here will take precedence over those in config/application.rb

  # The production environment is meant for finished, "live" apps.
  # Code is not reloaded between requests
  # Rails.logger = Logger.new(STDOUT)
  # Rails.logger.level = Logger::DEBUG
  
  config.cache_classes = true

  # Full error reports are disabled and caching is turned on
  config.consider_all_requests_local       = false
  config.action_controller.perform_caching = true

  # Specifies the header that your server uses for sending files
  #config.action_dispatch.x_sendfile_header = "X-Sendfile"

  # For nginx:
  # config.action_dispatch.x_sendfile_header = 'X-Accel-Redirect'

  # If you have no front-end server that supports something like X-Sendfile,
  # just comment this out and Rails will serve the files

  # See everything in the log (default is :info)
  config.log_level = :debug
  config.logger = Logger.new(File.join(Rails.root, 'log', Rails.env + '.log'))
  #config.logger = Logger.new(File.join('/shared/shipx/app/shared/log/testing.log'))
  #config.logger = Logger.new(File.join(Rails.root, 'log', Rails.env + '.log'))
  config.logger.level = :debug
  config.logger.formatter = proc do |severity, datetime, progname, msg|
   "[#{datetime.strftime('%Y-%m-%d %H:%M:%S.%6N')} #{severity} #{Process.pid}]- #{progname}: #{msg}\n"
  end

  config.action_dispatch.trusted_proxies = [
    IPAddr.new('10.70.80.12') # Example private network range of your proxy/load balancer
  ]
  # Use a different logger for distributed setups
  # config.logger = SyslogLogger.new

  # Use a different cache store in production
  # config.cache_store = :mem_cache_store
  config.eager_load = true
  #config.eager_load_paths += %W( #{Rails.root.to_s}/lib #{Rails.root.to_s}/lib/shipx #{Rails.root.to_s}/lib/password #{Rails.root.to_s}/app/models/concerns #{Rails.root.to_s}/lib/dwh)

  # Disable Rails's static asset server
  # In production, Apache or nginx will already do this
  #config.serve_static_assets = false

  # Enable serving of images, stylesheets, and javascripts from an asset server
  # config.action_controller.asset_host = "http://assets.example.com"

  # Disable delivery errors, bad email addresses will be ignored
  # config.action_mailer.raise_delivery_errors = false

  # Enable threaded mode
  # config.threadsafe!

  # Enable locale fallbacks for I18n (makes lookups for any locale fall back to
  # the I18n.default_locale when a translation can not be found)
  config.i18n.fallbacks = true

  # Send deprecation notices to registered listeners
  config.active_support.deprecation = :notify

  # Abhinav
  config.action_mailer.default_url_options = { :host => "testing.shipx.co.in" }

  # Compress JavaScripts and CSS
  config.assets.compress = true
   
  # Don't fallback to assets pipeline if a precompiled asset is missed
  config.assets.compile = false
   
  # Generate digests for assets URLs
  config.assets.digest = true
   
  # Defaults to Rails.root.join("public/assets")
  # config.assets.manifest = YOUR_PATH
   
  # Precompile additional assets (application.js, application.css, and all non-JS/CSS are already added)
  # config.assets.precompile += %w( search.js )
  config.assets.precompile += %w( mobile.js mobile2.js print.css mobile.css mobile2.css application_react_polyfill.js application_polyfill.js application_react.js application_react.css)
   
  # Force all access to the app over SSL, use Strict-Transport-Security, and use secure cookies.
  # config.force_ssl = true
end
