class HandleOutsourcedDeliveryWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(record_id, class_name, options = {})
    record = class_name.constantize.find_by(id: record_id)
    return unless record

    record.handle_outsourced_delivery(options.symbolize_keys)
  end
end
