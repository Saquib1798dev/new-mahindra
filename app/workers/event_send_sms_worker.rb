class EventSendSmsWorker
  include Sidekiq::Worker

  def perform(record_id, record_class, mobile_number, message, sender_id, company_id, content_id)
    record = record_class.constantize.find_by(id: record_id)
    return unless record

    record.send_sms(mobile_number, message, sender_id, company_id, content_id)
  end
end
