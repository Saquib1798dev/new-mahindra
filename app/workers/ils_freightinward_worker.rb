class IlsFreightinwardWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(users, response_body)
    Rails.logger.info("IlsFreightinwardIntegration: calling IlsFreightinwardWorker")
    NotificationMailer.ils_freightinward_email(users, response_body).deliver_now
  end
end
