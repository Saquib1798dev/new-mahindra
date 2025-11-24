class WelcomeShipperWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(user_id)
    user = User.find_by(id: user_id)
    return unless user
    Rails.logger.info "WelcomeShipperWorker Worker yml verify"
    Rails.logger.info "WelcomeShipperWorker verify yml file: #{ActiveRecord::Base.connection.current_database}"
    NotificationMailer.welcome_shipper(user).deliver_now
  end
end
