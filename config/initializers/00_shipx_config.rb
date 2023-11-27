module ShipxConfig
  class << self
    def get_config(hash, key, default)
      hash[key].nil? ? default : hash[key]
    end
  
    def default_settings
      YAML.load_file("config/shipx_config.yml").presence || {}
    end
  
    def specific_settings
      specific_file = "config/shipx_config/#{Rails.env}.yml"
      begin; specific = YAML.load_file(specific_file) if File.exists?(specific_file);  rescue; end 
    
      unless specific.present?
        puts("########## Unable to load environment specific shipx config: continuing with defaults")
        Rails.logger.info("########## Unable to load environment specific shipx config: continuing with defaults")
      end
      specific.presence || {}
    end

    def set_custom_login(settings)
      custom_login_page = get_config(settings, :custom_login_page, '')
      @custom_login_view = "custom_template_views/#{custom_login_page}" if custom_login_page.present?
    end

    def custom_login_view
      @custom_login_view
    end

    def set_custom_mobile_login(settings)
      custom_mobile_login_page = get_config(settings, :custom_mobile_login_page, '')
      @custom_mobile_login_view = "custom_template_views/#{custom_mobile_login_page}" if custom_mobile_login_page.present?
    end

    def custom_mobile_login_view
      @custom_mobile_login_view
    end

  end



  settings = default_settings.merge(specific_settings)

  DEFAULT_EMAIL_SENDER_ID = get_config(settings, :default_email_sender_id, 'ops@shipx.in')
  DEMO = get_config(settings, :demo, false)
  CURRENT_HOST_NAME =  get_config(settings, :host_url, 'http://www.shipx.in')
  CURRENT_HOST_NAME_HTTPS = get_config(settings, :host_url_secure, 'https://www.shipx.in')
  DEFAULT_LR_PREFIX = get_config(settings, :default_lr_prefix, "").to_s.strip

  set_custom_login(settings)
  set_custom_mobile_login(settings)

  Rails.application.config.tap do |config|
    config.force_ssl = get_config(settings, :force_ssl, true)

    config.shipx_ssl_port = get_config(settings, :ssl_port, 443)
    config.shipx_non_ssl_port = get_config(settings, :non_ssl_port, 80)

    config.shipx_production = get_config(settings, :production, true)
    config.shipx_notify_exception = get_config(settings, :notify_exception, false)
    config.shipx_override_asynch = get_config(settings, :override_asynch, false)
    config.shipx_default_theme = get_config(settings, :default_theme, nil)
    config.action_mailer.default_url_options = { :host => URI.parse(CURRENT_HOST_NAME).host }
    config.shipx_report_zip_threshold_kb = get_config(settings, :report_zip_threshold_kb, true)
    config.shipx_report_link_threshold_kb = get_config(settings, :report_link_threshold_kb, 1000)
    config.shipx_duplicate_trip_check = get_config(settings, :duplicate_trip_check_required, true)
    config.shipx_password_min_length = get_config(settings, :password_min_length, 12)
    config.shipx_default_password_scheme = get_config(settings, :default_password_scheme, "")
    config.shipx_exception_recipients = get_config(settings, :exception_recipients, %w{dev@shipx.in})
    config.shipx_multisession_allowed = get_config(settings, :multisession_allowed, true)
    config.shipx_session_timeout = get_config(settings, :session_timeout, 10.minutes)
    config.shipx_login_attempts_limit = get_config(settings, :login_attempts_limit, 9999)
    config.shipx_server_side_session = get_config(settings, :server_side_session, false)
    config.shipx_lock_user_after_login_attempts_limit = get_config(settings, :lock_user_after_login_attempts_limit, false)
    config.shipx_auto_unlock_user_duration = get_config(settings, :auto_unlock_user_duration, 1.day)
    config.validate_pincode = get_config(settings, :validate_pincode, true)
    config.shipx_exception_sms_recipients = get_config(settings, :exception_sms_recipients, %w(9900036230))
    config.disable_response_rating = get_config(settings, :disable_response_rating, false)
    config.disable_transport_order_extn_attrs = get_config(settings, :disable_transport_order_extn_attrs, false)
    config.analytics_enabled = get_config(settings, :analytics_enabled, false)
    config.root_domain = get_config(settings, :root_domain, "")
    config.default_metabase_base_url = get_config(settings, :default_metabase_base_url, "")
    config.default_metabase_api_key = get_config(settings, :default_metabase_api_key, "")
    config.validate_jpeg_pod = get_config(settings, :validate_jpeg_pod, "")
    config.validate_pdf_pod  = get_config(settings, :validate_pdf_pod, "")
    config.permission_deny_on_privilege_issue = get_config(settings, :permission_deny_on_privilege_issue, false )
    config.permission_deny_on_api_privilege_issue = get_config(settings, :permission_deny_on_api_privilege_issue, false)
    config.default_eta_based_on = get_config(settings, :default_eta_based_on, "Dispatch Date")
    config.default_apks_path = get_config(settings, :default_apks_path, "apks")
    config.limit_challan_visibility_by_facility = get_config(settings, :limit_challan_visibility_by_facility, false)
    config.generate_fake_events_date = get_config(settings, :generate_fake_events_date, Time.zone.parse("01 Jan 2020"))
    config.default_minimum_pod_date = get_config(settings, :default_minimum_pod_date, 3)   
    config.default_maximum_pod_date = get_config(settings, :default_maximum_pod_date, 15)
    config.paperclip_options = get_config(settings, :paperclip_options, {})
    config.restrict_concurrent_requests = get_config(settings, :restrict_concurrent_requests, {})
    config.eway_bill_process_enabled = get_config(settings, :eway_bill_process_enabled, false) 
    config.sealno_required_while_lr_dispatch = get_config(settings, :sealno_required_while_lr_dispatch, false)
    config.geocode_lr_consumer_address = get_config(settings, :geocode_lr_consumer_address, false)
    stand_by_servers = get_config(settings, :stand_by_servers, [])
    config.barcode_symbology = get_config(settings, :barcode_symbology, 'Code39')
    if stand_by_servers.present? && stand_by_servers.size > 1
      config.shipx_stand_by_server = (`hostname`.strip == stand_by_servers[0]) ? stand_by_servers[1] : stand_by_servers[0]
    else
      config.shipx_stand_by_server = nil
    end
    config.trusted_cache_stores = get_config(settings, :trusted_cache_stores, ["MemCacheStore"])
  
    if config.shipx_notify_exception.present?
      config.middleware.use ExceptionNotification::Rack,
        email: {
          email_prefix: "[Shipx #{Rails.env}] ",
          sender_address: DEFAULT_EMAIL_SENDER_ID,
          exception_recipients: config.shipx_exception_recipients
        }
    end
    config.shipx_sms_integration_class_name = get_config(settings, :sms_integration_class, nil)
    config.shipx_emergency_contact = get_config(settings, :emergency_contact, '')
    config.api_tracking_mode = get_config(settings, :api_tracking_mode, "basic")
    config.split_shipper_facility_for_request_creation = get_config(settings, :split_shipper_facility_for_request_creation, false)
    config.fuel_api_key = get_config(settings, :fuel_api_key, '')

  end
  
end
