class ProvisionDetailPostDataWorker
  include Sidekiq::Worker

  def perform(record_id, record_class)
    record = record_class.constantize.find_by(id: record_id)
    Rails.logger.info("inside the worker ProvisionDetailPostDataWorker for record_id: #{record_id} and record_class: #{record_class}")
    return unless record

    record.post_data
  end
end
