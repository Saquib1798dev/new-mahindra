class CreateOrUpdateCoordinateWorker
  include Sidekiq::Worker

  def perform(record_id, record_class)
    record = record_class.constantize.find_by(id: record_id)
    return unless record

    record.create_or_update_coordinate
    record.send(:create_or_update_coordinate)

  end
end
