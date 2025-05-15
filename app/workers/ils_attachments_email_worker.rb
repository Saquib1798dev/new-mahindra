class IlsAttachmentsEmailWorker
  include Sidekiq::Worker

  def perform(users, response_body)
    NotificationMailer.ils_attachments_email(users, redeliver_nowsponse_body).deliver_now
  end
end
