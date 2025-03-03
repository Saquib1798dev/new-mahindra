# config/initializers/sidekiq.rb

# Production environment
if Rails.env.production?
# Development environment
elsif Rails.env.development?
  Sidekiq.configure_server do |config|
    # Use specific Redis configuration for development from a YAML file (if needed)
    config.redis = YAML.load_file(Rails.root.join('config', 'sidekiq', 'sidekiq_development.yml'))
    Sidekiq::Logging.logger = Logger.new(File.join(Rails.root, 'log', 'sidekiq_development.log'))
  end

  Sidekiq.configure_client do |config|
    config.redis = { url: 'redis://localhost:6379/0' }  # Use local Redis for development
  end

# Testing environment
elsif Rails.env == 'testing'
  Sidekiq.configure_server do |config|
    # Load Redis configuration from the YAML file
    config.redis = YAML.load_file(Rails.root.join('config', 'sidekiq', 'sidekiq_testing.yml')).deep_symbolize_keys[:redis]
    Sidekiq::Logging.logger = Logger.new(File.join(Rails.root, 'log', 'sidekiq_testing.log'))
  end
  
  Sidekiq.configure_client do |config|
    # Use the same configuration for client
    config.redis = YAML.load_file(Rails.root.join('config', 'sidekiq', 'sidekiq_testing.yml')).deep_symbolize_keys[:redis]
  end  
end
