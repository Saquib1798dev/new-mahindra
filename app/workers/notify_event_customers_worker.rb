class NotifyEventCustomersWorker
  include Sidekiq::Worker

  def perform(record_id, class_name, event_id)
    Rails.logger.info("Inside NotifyCustomersWorker for #{class_name} ID: #{record_id} with event: #{event.inspect}")
    event = Event.find_by(id: event_id)
    record = class_name.constantize.find_by(id: record_id)
    return unless record

    record.notify_customers(event)
  end
end