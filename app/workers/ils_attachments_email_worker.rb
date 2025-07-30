class IlsAttachmentsEmailWorker
  include Sidekiq::Worker

  def perform(users, response_body)
    NotificationMailer.ils_attachments_email(users, response_body).deliver_now
  end
end
