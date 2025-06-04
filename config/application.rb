require File.expand_path('../boot', __FILE__)

require 'rails/all'
require 'ostruct'
require 'csv'
require 'will_paginate/array'
require_relative 'initializers/constants'
require_relative '../lib/shipx/currency_helper'
require_relative '../lib/shipx/manifest_import_helper'
require_relative '../lib/shipx/check_digit_helper'
require_relative '../lib/shipx/consignment_import_helper'
require_relative '../lib/shipx/ct_eventable'
require_relative '../lib/shipx/event_base_notifier'
require_relative '../lib/shipx/event_types'
require_relative '../lib/shipx/event_types'
require_relative '../lib/shipx/http_sender'
require_relative '../lib/shipx/multi_direction_coder'
require_relative '../lib/shipx/notifiable'
require_relative '../lib/shipx/pdf_helper'
require_relative '../lib/shipx/permissioned_entity'
require_relative '../lib/shipx/pods_to_zip_helper'
require_relative '../lib/shipx/proxy'
require_relative '../lib/shipx/rate_finder'
require_relative '../lib/shipx/semaphore'
require_relative '../lib/shipx/shipx_cache'
require_relative '../lib/shipx/shipx_exception'
require_relative '../lib/shipx/shipx_file_cache'
require_relative '../lib/shipx/shipx_geo_coder'
require_relative '../lib/shipx/shipx_status'
require_relative '../lib/shipx/simple_captcha_ext'
require_relative '../lib/shipx/sms_notifier'
require_relative '../lib/shipx/template_helper'
require_relative '../lib/shipx/transtech_helper'
require_relative '../lib/shipx/xslt'
require_relative '../lib/shipx/rules'
require_relative '../../app/workers/notify_event_customers_worker'
require_relative '../../app/workers/notify_event_service_providers_worker'

# If you have a Gemfile, require the gems listed there, including any gems
# you've limited to :test, :development, or :production.
if defined?(Bundler)
  # If you precompile assets before deploying to production, use this line
  Bundler.require *Rails.groups(:assets => %w(development test))
  # If you want your assets lazily compiled in production, use this line
  # Bundler.require(:default, :assets, Rails.env)
end

if Rack::Utils.respond_to?("key_space_limit=")
  Rack::Utils.key_space_limit = 1048576 # 16 times the default size
end

module Migration
  class Application < Rails::Application

    #due to this issue we added these two lines " ActionView::Template::Error (uninitialized constant #<Class:0x000055b4b91b3e60>::TemplateHelper in /lib/shipx/template_helper.rb
    load "#{Rails.root.to_s}/config/initializers/constants.rb" 
    #in order to ensure the proper loading  of the directories explicitly.
    # Dir[Rails.root.join('config', 'initializers', 'constants.rb')].each do |file|
    #   load file
    # end
    load "#{Rails.root.to_s}/lib/shipx/template_helper.rb"
    # Dir[Rails.root.join('lib', 'shipx', '*.rb')].each do |file|
    #   load file
    # end
    config.autoload_paths += %W(#{config.root}/app/custom_extensions)

    # Settings in config/environments/* take precedence over those specified here.
    # Application configuration should go into files in config/initializers
    # -- all .rb files in that directory are automatically loaded.
    load "#{Rails.root.to_s}/config/initializers/constants.rb"
    load "#{Rails.root.to_s}/lib/shipx/template_helper.rb"
    # Custom directories with classes and modules you want to be autoloadable.
    # config.autoload_paths += %W(#{config.root}/extras)
    config.autoload_paths += %W( #{Rails.root.to_s}/lib #{Rails.root.to_s}/lib/shipx #{Rails.root.to_s}/lib/password #{Rails.root.to_s}/app/models/concerns #{Rails.root.to_s}/lib/dwh #{Rails.root.to_s}/app/workers )
    #config.autoload_paths += %W(#{config.root}/app/models)
    #config.autoloader = :dcdcdcdccd

    # Only load the plugins named here, in the order given (default is alphabetical).
    # :all can be used as a placeholder for all plugins not explicitly named.
    # config.plugins = [ :exception_notification, :ssl_requirement, :all ]

    # Activate observers that should always be running.
    # config.active_record.observers = :cacher, :garbage_collector, :forum_observer
    config.active_record.observers = :event_observer

    # Set Time.zone default to the specified zone and make Active Record auto-convert to this zone.
    # Run "rake -D time" for a list of tasks for finding time zone names. Default is UTC.
    # config.time_zone = 'Central Time (US & Canada)'
    config.time_zone = 'Kolkata'

    #temp fix for strong params "ActiveModel::ForbiddenAttributesError"
    config.action_controller.permit_all_parameters = true

    # The default locale is :en and all translations from config/locales/*.rb,yml are auto loaded.
    # config.i18n.load_path += Dir[Rails.root.join('my', 'locales', '*.{rb,yml}').to_s]
    # config.i18n.default_locale = :de

    # JavaScript files you want as :defaults (application.js is always included).
    # config.action_view.javascript_expansions[:defaults] = %w(jquery rails)

    # Configure the default encoding used in templates for Ruby 1.9.
    config.encoding = "utf-8"

    # Configure sensitive parameters which will be filtered from the log file.
    config.filter_parameters += [:password]
    config.active_job.queue_adapter = :sidekiq

    #action mailer
    config.action_mailer.delivery_method = :smtp
    #config.action_mailer.deliver_later_queue_name = 'new_mailer'
    mailer_file_path = Rails.root.join('config', 'mailer.yml')
    config.action_mailer.smtp_settings = YAML.load(File.open(mailer_file_path)) if File.exists?(mailer_file_path)

=begin
    config.action_controller.session = {
      :session_key => '_transtech_session',
      :secret      => 'b585da46ba31a94937bf9cd9c4533905c82030f34085ea964ba3a79294f335c23035edc8d75a7df4735883b80fa5f2e7c343ee0d26313483a1ef8181f782163e'
    }
=end
    config.assets.enabled = true
    config.assets.version = '1.0'
    config.i18n.enforce_available_locales = false
    config.middleware.use Rack::ContentLength

    config.nodbprepare = true

    #cache config loader
    cache_config_path = Rails.root.join('config', 'cache.yml')
    cache_settings = YAML.load_file(cache_config_path) if File.exists?(cache_config_path)
    cache_store = cache_settings[Rails.env] if cache_settings.present?
    config.cache_store = cache_store if cache_store.present?
  end
end
require 'shipx'
