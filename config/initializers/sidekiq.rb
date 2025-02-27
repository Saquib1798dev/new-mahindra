Sidekiq.configure_server do |config|
  if Rails.env.development?
    config.redis = { url: 'redis://localhost:6379/0'}
  elsif Rails.env == 'testing'
    config.redis = {
      url: 'redis://logifreight.redis.cache.windows.net:6380/0',
      password: '3L5o01lxbtljFLWgMMjjt6OEqmak3mClOAzCaPArfAc=',
      ssl: true
    }
  end
end

Sidekiq.configure_client do |config|
  if Rails.env.development?
    config.redis = { url: 'redis://localhost:6379/0' }
  elsif Rails.env == 'testing'
    config.redis = {
      url: 'redis://logifreight.redis.cache.windows.net:6380/0',
      password: '3L5o01lxbtljFLWgMMjjt6OEqmak3mClOAzCaPArfAc=',
      ssl: true
    }
  end
end
