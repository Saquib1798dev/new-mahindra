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
    # Use the Redis connection for testing from the external server (Azure Redis for testing)
    config.redis = {
      url: 'redis://logifreight.redis.cache.windows.net:6380/0',
      password: '3L5o01lxbtljFLWgMMjjt6OEqmak3mClOAzCaPArfAc=',
      ssl: true
    }
    Sidekiq::Logging.logger = Logger.new(File.join(Rails.root, 'log', 'sidekiq_testing.log'))
  end

  Sidekiq.configure_client do |config|
    config.redis = {
      url: 'redis://logifreight.redis.cache.windows.net:6380/0',
      password: '3L5o01lxbtljFLWgMMjjt6OEqmak3mClOAzCaPArfAc=',
      ssl: true
    }
  end
end
