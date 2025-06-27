class EventSendSmsWorker
  include Sidekiq::Worker

  def perform(record_class, mobile_number, message, sender_id, company_id, content_id)
    record = record_class.constantize
    return unless record

    record.new.send_sms(mobile_number, message, sender_id, company_id, content_id)
  end
end
