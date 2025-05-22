class ProvisionHeaderPostDataWorker
  include Sidekiq::Worker

  def perform(record_id, record_class)
    record = record_class.constantize.find_by(id: record_id)
    return unless record

    record.post_data
  end
end
