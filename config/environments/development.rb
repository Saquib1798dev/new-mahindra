Migration::Application.configure do
  # Settings specified here will take precedence over those in config/application.rb
  # In the development environment your application's code is reloaded on
  # every request.  This slows down response time but is perfect for development
  # since you don't have to restart the webserver when you make code changes.
  config.cache_classes = false
  config.consider_all_requests_local       = true
  config.action_controller.perform_caching = true
  # Log error messages when you accidentally call methods on nil.
  config.whiny_nils = true
  # Show full error reports and disable caching
  #config.action_view.debug_rjs             = true
  # Don't care if the mailer can't send
  config.action_mailer.raise_delivery_errors = false
  # Print deprecation notices to the Rails logger
  config.active_support.deprecation = :log
  config.log_level = :debug
  config.logger = Logger.new(Rails.root.join("log", "#{Rails.env}.log"), "daily")
  # config.logger = Logger.new(File.join('/shared/shipx/app/shared/log/development.log'))
  config.logger.level = :debug
  config.logger.formatter = proc do |severity, datetime, progname, msg|
   "[#{datetime.strftime('%Y-%m-%d %H:%M:%S.%6N')} #{severity} #{Process.pid}]- #{progname}: #{msg}\n"
  end
  # Only use best-standards-support built into browsers
  config.action_dispatch.best_standards_support = :builtin
  config.action_dispatch.trusted_proxies = [
    IPAddr.new('127.0.0.1/8') # Example private network range of your proxy/load balancer
    # IPAddr.new('192.168.0.0/16'),
]
=begin
  require 'rack/bug'
  ActionController::Dispatcher.middleware.use "Rack::Bug",
    :secret_key => 'b585da46ba31a94937bf9cd9c4533905c82030f34085ea964ba3a79294f335c23035edc8d75a7df4735883b80fa5f2e7c343ee0d26313483a1ef8181f782163e',
    :password   => 'shipx'
=end
  # Abhinav
  config.action_mailer.default_url_options = { :host => "localhost:3000" }
  # Do not compress assets
  config.assets.compress = false
  config.assets.check_precompiled_asset = false
  # Expands the lines which load the assets
  config.assets.debug = true
end
# silence_warnings do
#   begin
#     require 'pry'
#     IRB = Pry
#   rescue LoadError
#   end
# end
# Disable Assets logging in development mode
# Code taken from here: https://github.com/rails/rails/issues/2639#issuecomment-6591735
class DisableAssetsLogger
  def initialize(app)
    @app = app
    if Rails.application.assets
      Rails.application.assets.logger = Logger.new('/dev/null')
    end
    #commented this code so that we should not get the undefined logger issue
    #Rails.application.assets.logger = Logger.new('/dev/null')
  end
 
  def call(env)
    previous_level = Rails.logger.level
    Rails.logger.level = Logger::ERROR if env['PATH_INFO'].index("/assets/") == 0
    @app&.call(env)
  ensure
    Rails.logger.level = previous_level
  end
end
Rails.application.config.middleware.insert_before Rails::Rack::Logger, DisableAssetsLogger
