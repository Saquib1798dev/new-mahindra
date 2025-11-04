class CreateOrUpdateCoordinateWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'coordinate'
  def perform(record_id, record_class)
    record = record_class.constantize.find(record_id)
    record.send(:create_or_update_coordinate)
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "CreateOrUpdateCoordinateWorker: Not found ID=#{record_id} (#{e.class}: #{e.message})"
    raise
  end
end