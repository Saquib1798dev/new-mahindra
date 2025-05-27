class ServiceProviderActivatedWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(user_id, raw_password, env)
    user = User.find_by(id: user_id)
    return unless user

    NotificationMailer.service_provider_activated(user, raw_password, env).deliver_now
  end
end
