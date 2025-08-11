class CreateOrUpdateCoordinateWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'addnl'
  def perform(record_id, record_class)
    record = record_class.constantize.find_by(id: record_id)
    return unless record

    record.send(:create_or_update_coordinate)
  end
end
