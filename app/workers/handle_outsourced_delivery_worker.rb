class HandleOutsourcedDeliveryWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(record_id, class_name, options = {})
    record = class_name.constantize.find(record_id)
    record.handle_outsourced_delivery(options.symbolize_keys)
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "HandleOutsourcedDeliveryWorker: Not found #{class_name} ID      =#{record_id} (#{e.class}: #{e.message})"       
    raise  # re-raise so Sidekiq marks as failed (no silent swallow)
  end
end
