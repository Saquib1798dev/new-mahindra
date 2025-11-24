# config/initializers/sidekiq.rb
require 'logger'
require 'active_support/tagged_logging'

class SidekiqLogFormatter < Logger::Formatter
  def call(severity, time, progname, msg)
    "[#{time.strftime('%Y-%m-%d %H:%M:%S')}] #{severity}: #{msg}\n"
  end
end

# Production environment
if Rails.env.production?
  Sidekiq.configure_server do |config|
    config.server_middleware do |chain|
      chain.add SidekiqJobLogger
    end
    # Explicitly load the YAML configuration file
    redis_config_path = Rails.root.join('config', 'sidekiq', 'sidekiq_production.yml')
  
    if File.exist?(redis_config_path)
      # Read the file and process it with ERB to substitute environment variables
      redis_config = YAML.load(ERB.new(File.read(redis_config_path)).result)
      
      if redis_config && redis_config['redis']
        # Assign the redis configuration to Sidekiq
        redis_options = redis_config['redis']['production'].merge(
          timeout: 10,
          ssl_params: { verify_mode: OpenSSL::SSL::VERIFY_NONE },
          size: 50 # for server; change to 10 for client
        )
        config.redis = redis_options
        Rails.logger.info "Sidekiq redis configuration loaded successfully."
      else
        # Log the error if redis config is missing in the YAML file
        Rails.logger.error "Sidekiq redis configuration missing in the YAML file."
      end
    else
      # If the file doesn't exist, log an error
      Rails.logger.error "Sidekiq config file not found at #{redis_config_path}"
    end
  
    # Configure Sidekiq's logging (optional)
    logger = Logger.new(File.join(Rails.root, 'log', 'sidekiq_production.log'))
    logger.formatter = SidekiqLogFormatter.new
    tagged_logger = ActiveSupport::TaggedLogging.new(logger)
    Sidekiq::Logging.logger = tagged_logger
  end
  
  Sidekiq.configure_client do |config|
    # Explicitly load the YAML configuration file
    redis_config_path = Rails.root.join('config', 'sidekiq', 'sidekiq_production.yml')
  
    if File.exist?(redis_config_path)
      # Read the file and process it with ERB to substitute environment variables
      redis_config = YAML.load(ERB.new(File.read(redis_config_path)).result)
      
      if redis_config && redis_config['redis']
        # Assign the redis configuration to Sidekiq
        redis_options = redis_config['redis']['production'].merge(
          timeout: 10,
          ssl_params: { verify_mode: OpenSSL::SSL::VERIFY_NONE },
          size: 20 # for server; change to 10 for client
        )
        config.redis = redis_options
      else
        # Log the error if redis config is missing in the YAML file
        Rails.logger.error "Sidekiq redis configuration missing in the YAML file."
      end
    else
      # If the file doesn't exist, log an error
      Rails.logger.error "Sidekiq config file not found at #{redis_config_path}"
    end
  end
elsif Rails.env.development?
  Sidekiq.configure_server do |config|
    config.server_middleware do |chain|
      chain.add SidekiqJobLogger
    end
    begin
      sidekiq_db_config = YAML.load_file(Rails.root.join("config", "development_sidekiq_database.yml"))[Rails.env]
      ActiveRecord::Base.establish_connection(sidekiq_db_config)
      Rails.logger.info "Sidekiq connected to custom DB: #{sidekiq_db_config['database']}"
      Rails.logger.info "[SIDEKIQ-DB] Loaded from: sidekiq_database.yml"
      Rails.logger.info "[SIDEKIQ-DB] Connected DB: #{sidekiq_db_config['database']}"
      Rails.logger.info "[SIDEKIQ-DB] Host: #{sidekiq_db_config['host']}"
      Rails.logger.info "[SIDEKIQ-DB] User: #{sidekiq_db_config['username']}"
      Rails.logger.info "[SIDEKIQ-DB] User: #{sidekiq_db_config['pool']}"
    rescue => e
      Rails.logger.error "Sidekiq DB connection error: #{e.message}"
    end

    # Use specific Redis configuration for development from a YAML file (if needed)
    config.redis = YAML.load_file(Rails.root.join('config', 'sidekiq', 'sidekiq_development.yml'))
    # Sidekiq::Logging.logger = Logger.new(File.join(Rails.root, 'log', 'sidekiq_development.log'))
   logger = Logger.new(Rails.root.join('log/sidekiq_development.log'))
   logger.formatter = SidekiqLogFormatter.new
   tagged_logger = ActiveSupport::TaggedLogging.new(logger)
   Sidekiq::Logging.logger = tagged_logger
  end

  Sidekiq.configure_client do |config|
    config.redis = { url: 'redis://localhost:6379/0' }  # Use local Redis for development
  end
    
    # Testing environment
elsif Rails.env == 'testing'
  CONFIG = YAML.load_file(Rails.root.join('config', 'sidekiq_configurations.yml'))
  server_ip = Socket.ip_address_list.detect(&:ipv4_private?).ip_address
  if server_ip == CONFIG['testing']['testing_ip']
    Sidekiq.configure_server do |config|
      config.server_middleware do |chain|
        chain.add SidekiqJobLogger
      end
    begin
      sidekiq_db_config = YAML.load_file(Rails.root.join("config", "testing_sidekiq_database.yml"))[Rails.env]
      ActiveRecord::Base.establish_connection(sidekiq_db_config)
      Rails.logger.info "Sidekiq connected to custom DB: #{sidekiq_db_config['database']}"
      Rails.logger.info "[SIDEKIQ-DB] Loaded from: sidekiq_database.yml"
      Rails.logger.info "[SIDEKIQ-DB] Connected DB: #{sidekiq_db_config['database']}"
      Rails.logger.info "[SIDEKIQ-DB] Host: #{sidekiq_db_config['host']}"
      Rails.logger.info "[SIDEKIQ-DB] User: #{sidekiq_db_config['username']}"
      Rails.logger.info "[SIDEKIQ-DB] User: #{sidekiq_db_config['pool']}"
    rescue => e
      Rails.logger.error "Sidekiq DB connection error: #{e.message}"
    end
      # Explicitly load the YAML configuration file
      redis_config_path = Rails.root.join('config', 'sidekiq', 'sidekiq_testing.yml')
    
      if File.exist?(redis_config_path)
        # Read the file and process it with ERB to substitute environment variables
        redis_config = YAML.load(ERB.new(File.read(redis_config_path)).result)
        
        if redis_config && redis_config['redis']
          # Assign the redis configuration to Sidekiq
          redis_options = redis_config['redis']['qa'].merge(
            timeout: 10,
            ssl_params: { verify_mode: OpenSSL::SSL::VERIFY_NONE },
            size: 50 # for server; change to 10 for client
          )
          config.redis = redis_options
          Rails.logger.info "Sidekiq redis configuration loaded successfully."
        else
          # Log the error if redis config is missing in the YAML file
          Rails.logger.error "Sidekiq redis configuration missing in the YAML file."
        end
      else
        # If the file doesn't exist, log an error
        Rails.logger.error "Sidekiq config file not found at #{redis_config_path}"
      end
    
      # Configure Sidekiq's logging (optional)
      logger = Logger.new(File.join(Rails.root, 'log', 'sidekiq_testing.log'))
      logger.formatter = SidekiqLogFormatter.new
      tagged_logger = ActiveSupport::TaggedLogging.new(logger)
      Sidekiq::Logging.logger = tagged_logger
    end
    
    Sidekiq.configure_client do |config|
      # Explicitly load the YAML configuration file
      redis_config_path = Rails.root.join('config', 'sidekiq', 'sidekiq_testing.yml')
    
      if File.exist?(redis_config_path)
        # Read the file and process it with ERB to substitute environment variables
        redis_config = YAML.load(ERB.new(File.read(redis_config_path)).result)
        
        if redis_config && redis_config['redis']
          # Assign the redis configuration to Sidekiq
          redis_options = redis_config['redis']['qa'].merge(
            timeout: 10,
            ssl_params: { verify_mode: OpenSSL::SSL::VERIFY_NONE },
            size: 20 # for server; change to 10 for client
          )
          config.redis = redis_options
        else
          # Log the error if redis config is missing in the YAML file
          Rails.logger.error "Sidekiq redis configuration missing in the YAML file."
        end
      else
        # If the file doesn't exist, log an error
        Rails.logger.error "Sidekiq config file not found at #{redis_config_path}"
      end
    end
  else
    Sidekiq.configure_server do |config|
      # Explicitly load the YAML configuration file
      redis_config_path = Rails.root.join('config', 'sidekiq', 'sidekiq_testing.yml')
    
      if File.exist?(redis_config_path)
        # Read the file and process it with ERB to substitute environment variables
        redis_config = YAML.load(ERB.new(File.read(redis_config_path)).result)
        
        if redis_config && redis_config['redis']
          # Assign the redis configuration to Sidekiq
          config.redis = redis_config['redis']['dev']
          Rails.logger.info "Sidekiq redis configuration loaded successfully."
        else
          # Log the error if redis config is missing in the YAML file
          Rails.logger.error "Sidekiq redis configuration missing in the YAML file."
        end
      else
        # If the file doesn't exist, log an error
        Rails.logger.error "Sidekiq config file not found at #{redis_config_path}"
      end
    
      # Configure Sidekiq's logging (optional)
      Sidekiq::Logging.logger = Logger.new(File.join(Rails.root, 'log', 'sidekiq_testing.log'))
    end
    
    Sidekiq.configure_client do |config|
      # Explicitly load the YAML configuration file
      redis_config_path = Rails.root.join('config', 'sidekiq', 'sidekiq_testing.yml')
    
      if File.exist?(redis_config_path)
        # Read the file and process it with ERB to substitute environment variables
        redis_config = YAML.load(ERB.new(File.read(redis_config_path)).result)
        
        if redis_config && redis_config['redis']
          # Assign the redis configuration to Sidekiq
          config.redis = redis_config['redis']['dev']
        else
          # Log the error if redis config is missing in the YAML file
          Rails.logger.error "Sidekiq redis configuration missing in the YAML file."
        end
      else
        # If the file doesn't exist, log an error
        Rails.logger.error "Sidekiq config file not found at #{redis_config_path}"
      end
    end 
  end
end 