class SangtiErrorMailerWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'addnl'

  def perform(users, response_body, trip_id)
    NotificationMailer.sangti_error_mailer(users, response_body, trip_id).deliver_now
  end
end
