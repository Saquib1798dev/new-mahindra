# app/workers/notification_sms_failed_worker.rb
class NotificationSmsFailedWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(message, mobile_number, error)
    NotificationMailer.sms_failed(message, mobile_number, error).deliver_now
  end
end
