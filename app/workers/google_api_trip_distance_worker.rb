class GoogleApiTripDistanceWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'coordinate'

  def perform(record_id, update_flag = true, retry_flag = false)
    manifest = Manifest.find(record_id)
    manifest.google_api_trip_distance(update_flag, retry_flag)
  rescue ActiveRecord::RecordNotFound => e    
    Rails.logger.error "GoogleApiTripDistanceWorker: Not found ID=#{record_id} (#{e.class}: #{e.message})"
    raise  # re-raise so Sidekiq
  end
end
