class WelcomeShipperWithPasswordWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(user_id)
    user = User.find_by(id: user_id)
    return unless user

    NotificationMailer.welcome_shipper_with_password(user, user.password).deliver_now
  end
end
