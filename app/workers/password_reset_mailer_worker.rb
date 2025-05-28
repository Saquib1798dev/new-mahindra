class PasswordResetMailerWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(user_id, email_subject, content)
    user = User.find_by(id: user_id)
    return unless user

    NotificationMailer.password_reset(user, email_subject, content).deliver_now
  end
end
