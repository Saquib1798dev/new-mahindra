class ServiceProviderActivatedWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(user_id, raw_password, env)
    user = User.find(user_id)
    NotificationMailer.service_provider_activated(user, raw_password, env).deliver_now
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "ServiceProviderActivatedWorker: Not found ID=#{user_id} (#{e.class}: #{e.message})"
    raise
  end
end
